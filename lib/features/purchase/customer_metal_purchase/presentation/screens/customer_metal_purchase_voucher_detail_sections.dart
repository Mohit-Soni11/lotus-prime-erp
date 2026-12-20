part of 'customer_metal_purchase_voucher_detail_screen.dart';

class _SellerPanel extends StatelessWidget {
  final CustomerMetalPurchaseVoucherDetail voucher;

  const _SellerPanel({required this.voucher});

  @override
  Widget build(BuildContext context) {
    return _InfoPanel(
      title: 'Seller Details',
      icon: Icons.person_search_rounded,
      action: voucher.hasSellerPhoto
          ? IconButton(
              tooltip: 'View seller photo',
              onPressed: () => _showSellerPhoto(context, voucher),
              icon: const Icon(Icons.image_search_rounded),
            )
          : null,
      children: [
        _InfoRow(label: 'Seller', value: voucher.partyName),
        _InfoRow(label: 'Mobile', value: _optional(voucher.mobile)),
        _InfoRow(label: 'City', value: _optional(voucher.city)),
        _InfoRow(label: 'PAN', value: _optional(voucher.panNumber)),
      ],
    );
  }

  void _showSellerPhoto(
    BuildContext context,
    CustomerMetalPurchaseVoucherDetail voucher,
  ) {
    final path = voucher.sellerPhotoPath?.trim();
    if (path == null || path.isEmpty || !File(path).existsSync()) {
      AppNoticeMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seller photo file was not found.')),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: PurchaseEntryColors.bodyPanel,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 8, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Seller Photo', style: _titleStyle(18)),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: PurchaseEntryColors.bodyBorder),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(File(path), fit: BoxFit.contain),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PaymentPanel extends StatelessWidget {
  final CustomerMetalPurchaseVoucherDetail voucher;

  const _PaymentPanel({required this.voucher});

  @override
  Widget build(BuildContext context) {
    return _InfoPanel(
      title: 'Payment Breakdown',
      icon: Icons.account_balance_rounded,
      children: [
        _InfoRow(
          label: 'Cash',
          value: CustomerMetalPurchaseFormatters.amount(voucher.cashPaid),
        ),
        _InfoRow(
          label: 'UPI',
          value: CustomerMetalPurchaseFormatters.amount(voucher.upiPaid),
        ),
        _InfoRow(
          label: 'Bank',
          value: CustomerMetalPurchaseFormatters.amount(voucher.bankPaid),
        ),
        _InfoRow(
          label: 'Card',
          value: CustomerMetalPurchaseFormatters.amount(voucher.cardPaid),
        ),
        _InfoRow(
          label: 'Promise Date',
          value: voucher.promiseDate == null
              ? 'Not Applicable'
              : CustomerMetalPurchaseFormatters.date(voucher.promiseDate!),
        ),
      ],
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? action;
  final List<Widget> children;

  const _InfoPanel({
    required this.title,
    required this.icon,
    required this.children,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: PurchaseEntryColors.purchaseAccent),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: _titleStyle(17))),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(label, style: _labelStyle()),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: _valueStyle(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemLinesTable extends StatelessWidget {
  final List<CustomerMetalPurchaseVoucherLine> lines;

  const _ItemLinesTable({required this.lines});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Icon(
                  Icons.view_list_rounded,
                  size: 19,
                  color: PurchaseEntryColors.purchaseAccent,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text('Item Lines', style: _titleStyle(17))),
                _StatusPill(
                  label: '${lines.length} item(s)',
                  color: PurchaseEntryColors.purchaseAccent,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: PurchaseEntryColors.bodyBorder),
          if (lines.isEmpty)
            const Padding(
              padding: EdgeInsets.all(18),
              child: CustomerMetalPurchaseEmptyState(
                message: 'No item lines are recorded for this voucher.',
              ),
            )
          else
            Scrollbar(
              thumbVisibility: true,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    PurchaseEntryColors.cardHoverBg,
                  ),
                  headingTextStyle: PurchaseEntryStyles.tableColumnHeader,
                  dataTextStyle: _tableTextStyle(),
                  columnSpacing: 28,
                  horizontalMargin: 18,
                  columns: const [
                    DataColumn(label: Text('#')),
                    DataColumn(label: Text('Metal')),
                    DataColumn(label: Text('Description')),
                    DataColumn(label: Text('Gross')),
                    DataColumn(label: Text('Less')),
                    DataColumn(label: Text('Net')),
                    DataColumn(label: Text('Purity')),
                    DataColumn(label: Text('Fine')),
                    DataColumn(label: Text('Rate')),
                    DataColumn(label: Text('Qty')),
                    DataColumn(label: Text('Amount')),
                  ],
                  rows: [
                    for (final line in lines)
                      DataRow(
                        cells: [
                          DataCell(Text('${line.lineNo}')),
                          DataCell(Text(line.metalType)),
                          DataCell(
                            SizedBox(
                              width: 220,
                              child: Text(
                                line.itemDescription,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              CustomerMetalPurchaseFormatters.weight(
                                line.grossWeight,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              CustomerMetalPurchaseFormatters.weight(
                                line.lessWeight,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              CustomerMetalPurchaseFormatters.weight(
                                line.netWeight,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              CustomerMetalPurchaseFormatters.purity(
                                line.purity,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              CustomerMetalPurchaseFormatters.weight(
                                line.fineWeight,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(CustomerMetalPurchaseFormatters.rate(
                                line.rate)),
                          ),
                          DataCell(Text('${line.quantity}')),
                          DataCell(
                            Text(
                              CustomerMetalPurchaseFormatters.amount(
                                line.lineAmount,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.inter(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w900,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _MetricData {
  final String label;
  final String value;
  final IconData icon;

  const _MetricData(this.label, this.value, this.icon);
}

BoxDecoration _panelDecoration() {
  return BoxDecoration(
    color: PurchaseEntryColors.bodyPanel,
    borderRadius: BorderRadius.circular(8),
    border: Border.all(color: PurchaseEntryColors.bodyBorder),
    boxShadow: const [
      BoxShadow(
        color: PurchaseEntryColors.shadowLight,
        blurRadius: 14,
        offset: Offset(0, 6),
      ),
    ],
  );
}

String _optional(String? value) {
  final normalized = value?.trim();
  return normalized == null || normalized.isEmpty ? 'Not Recorded' : normalized;
}

TextStyle _titleStyle(double size) {
  return GoogleFonts.inter(
    fontSize: size,
    fontWeight: FontWeight.w900,
    letterSpacing: 0,
    color: PurchaseEntryColors.textMain,
  );
}

TextStyle _labelStyle() {
  return GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
    color: PurchaseEntryColors.shellMuted,
  );
}

TextStyle _valueStyle() {
  return GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
    color: PurchaseEntryColors.textMain,
  );
}

TextStyle _mutedStyle() {
  return GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    color: PurchaseEntryColors.textMuted.withValues(alpha: 0.64),
  );
}

TextStyle _tableTextStyle() {
  return GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    color: PurchaseEntryColors.textMain,
  );
}
