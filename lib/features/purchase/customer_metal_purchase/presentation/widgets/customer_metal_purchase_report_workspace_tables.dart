part of 'customer_metal_purchase_report_workspace.dart';

class _MetalSummaryTable extends StatelessWidget {
  final String periodLabel;
  final Map<CustomerMetalPurchaseMetal, CustomerMetalPurchaseMetalSummary>
      summaries;

  const _MetalSummaryTable({
    required this.periodLabel,
    required this.summaries,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ReportSectionHeader(
          title: 'Metal Purchase Summary',
          subtitle:
              'Metal-wise settlement value, payout and weight for $periodLabel',
        ),
        const SizedBox(height: 10),
        _ReportSurface(
          padding: EdgeInsets.zero,
          child: DataTable(
            headingRowHeight: 48,
            columnSpacing: 30,
            headingTextStyle: _tableHeadingStyle,
            dataTextStyle: _tableBodyStyle,
            columns: const [
              DataColumn(label: Text('Metal')),
              DataColumn(label: Text('Net Weight')),
              DataColumn(label: Text('Fine Weight')),
              DataColumn(label: Text('Purchase Value')),
              DataColumn(label: Text('Paid')),
              DataColumn(label: Text('Pending')),
              DataColumn(label: Text('Lines')),
              DataColumn(label: Text('Sellers')),
            ],
            rows: [
              for (final entry in summaries.entries)
                DataRow(
                  cells: [
                    DataCell(Text(entry.key.label)),
                    DataCell(
                      Text(
                        CustomerMetalPurchaseFormatters.weight(
                          entry.value.netWeight,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        CustomerMetalPurchaseFormatters.weight(
                          entry.value.fineWeight,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(CustomerMetalPurchaseFormatters.amount(
                        entry.value.amount,
                      )),
                    ),
                    DataCell(
                      Text(CustomerMetalPurchaseFormatters.amount(
                        entry.value.paidAmount,
                      )),
                    ),
                    DataCell(
                      Text(
                        CustomerMetalPurchaseFormatters.amount(
                          entry.value.pendingAmount,
                        ),
                        style: entry.value.pendingAmount > 0.005
                            ? _tableBodyStyle.copyWith(
                                color: PurchaseEntryColors.danger,
                                fontWeight: FontWeight.w900,
                              )
                            : null,
                      ),
                    ),
                    DataCell(Text(entry.value.entryCount.toString())),
                    DataCell(Text(entry.value.customerCount.toString())),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SellerSummaryTable extends StatelessWidget {
  final String periodLabel;
  final List<CustomerMetalPurchaseSellerSummary> summaries;

  const _SellerSummaryTable({
    required this.periodLabel,
    required this.summaries,
  });

  @override
  Widget build(BuildContext context) {
    if (summaries.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ReportSectionHeader(
            title: 'Seller Purchase Summary',
            subtitle: 'No seller records found for $periodLabel',
          ),
          const SizedBox(height: 10),
          const CustomerMetalPurchaseEmptyState(
            message: 'No seller summary found for this period.',
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ReportSectionHeader(
          title: 'Seller Purchase Summary',
          subtitle:
              '${summaries.length} sellers with purchase activity for $periodLabel',
        ),
        const SizedBox(height: 10),
        _ReportSurface(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 48,
              columnSpacing: 28,
              headingTextStyle: _tableHeadingStyle,
              dataTextStyle: _tableBodyStyle,
              columns: const [
                DataColumn(label: Text('Seller')),
                DataColumn(label: Text('Mobile')),
                DataColumn(label: Text('Fine Weight')),
                DataColumn(label: Text('Purchase Value')),
                DataColumn(label: Text('Paid')),
                DataColumn(label: Text('Pending')),
                DataColumn(label: Text('Vouchers')),
                DataColumn(label: Text('Lines')),
              ],
              rows: [
                for (final summary in summaries)
                  DataRow(
                    cells: [
                      DataCell(Text(summary.sellerName)),
                      DataCell(Text(summary.mobile ?? 'Not recorded')),
                      DataCell(
                        Text(CustomerMetalPurchaseFormatters.weight(
                          summary.fineWeight,
                        )),
                      ),
                      DataCell(
                        Text(CustomerMetalPurchaseFormatters.amount(
                          summary.amount,
                        )),
                      ),
                      DataCell(
                        Text(CustomerMetalPurchaseFormatters.amount(
                          summary.paidAmount,
                        )),
                      ),
                      DataCell(
                        Text(
                          CustomerMetalPurchaseFormatters.amount(
                            summary.pendingAmount,
                          ),
                          style: summary.pendingAmount > 0.005
                              ? _tableBodyStyle.copyWith(
                                  color: PurchaseEntryColors.danger,
                                  fontWeight: FontWeight.w900,
                                )
                              : null,
                        ),
                      ),
                      DataCell(Text(summary.voucherCount.toString())),
                      DataCell(Text(summary.entryCount.toString())),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PaymentSummaryPanel extends StatelessWidget {
  final String periodLabel;
  final CustomerMetalPurchaseDashboardSummary summary;

  const _PaymentSummaryPanel({
    required this.periodLabel,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ReportSectionHeader(
          title: 'Payout Mode Summary',
          subtitle: 'Seller payout collection split for $periodLabel',
        ),
        const SizedBox(height: 10),
        _ReportSurface(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900 ? 4 : 2;
              const spacing = 12.0;
              final width =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  _MetricCard(
                    width: width,
                    label: 'Cash Paid',
                    value: CustomerMetalPurchaseFormatters.amount(
                      summary.cashPaid,
                    ),
                    icon: Icons.payments_rounded,
                  ),
                  _MetricCard(
                    width: width,
                    label: 'UPI Paid',
                    value: CustomerMetalPurchaseFormatters.amount(
                      summary.upiPaid,
                    ),
                    icon: Icons.account_balance_rounded,
                  ),
                  _MetricCard(
                    width: width,
                    label: 'Bank Paid',
                    value: CustomerMetalPurchaseFormatters.amount(
                      summary.bankPaid,
                    ),
                    icon: Icons.account_balance_wallet_rounded,
                  ),
                  _MetricCard(
                    width: width,
                    label: 'Card Paid',
                    value: CustomerMetalPurchaseFormatters.amount(
                      summary.cardPaid,
                    ),
                    icon: Icons.credit_card_rounded,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ReportSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _ReportSurface({
    required this.child,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E0D8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _MetricCard extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final IconData icon;

  const _MetricCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    const accent = PurchaseEntryColors.purchaseAccent;

    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: accent.withValues(alpha: 0.18)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0B1220),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final TextStyle _tableHeadingStyle = GoogleFonts.inter(
  fontSize: 12,
  fontWeight: FontWeight.w900,
  color: Colors.black,
);

final TextStyle _tableBodyStyle = GoogleFonts.inter(
  fontSize: 12,
  fontWeight: FontWeight.w700,
  color: Colors.black,
);
