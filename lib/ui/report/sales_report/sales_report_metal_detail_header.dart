part of 'sales_report_metal_detail_screen.dart';

class _MetalLedgerHeader extends StatelessWidget {
  final String metalTitle;

  const _MetalLedgerHeader({
    required this.metalTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$metalTitle Sales Ledger',
          style: SalesReportStyles.pageTitle.copyWith(
            color: SalesReportColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Monthly invoice, GST, making and item movement',
          style: SalesReportStyles.body.copyWith(
            color: SalesReportColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _NoMetalSalesState extends StatelessWidget {
  final String metalTitle;
  final String monthLabel;

  const _NoMetalSalesState({
    required this.metalTitle,
    required this.monthLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: SalesReportStyles.panel(),
      child: Row(
        children: [
          const Icon(
            Icons.receipt_long_rounded,
            color: SalesReportColors.brandGold,
            size: 30,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              '$monthLabel mein $metalTitle sales record available nahi hai.',
              style: SalesReportStyles.body.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: SalesReportColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _DetailErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: SalesReportStyles.panel(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFC63F3F),
              size: 32,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              style: SalesReportStyles.body.copyWith(
                color: SalesReportColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(SalesReportIcons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
