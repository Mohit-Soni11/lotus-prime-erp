part of '../stock_summary_screen.dart';

class _StockSummaryAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const _StockSummaryAppBar({
    required this.onBack,
    required this.onRefresh,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: Icons.dashboard_customize_rounded,
        title: 'STOCK SUMMARY',
        actions: [
          IconButton(
              tooltip: 'Refresh',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white))
        ],
      );
}
