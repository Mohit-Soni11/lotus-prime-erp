part of '../stock_activity_screen.dart';

class _StockActivityAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const _StockActivityAppBar({
    required this.onBack,
    required this.onRefresh,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: Icons.timeline_rounded,
        title: 'STOCK ACTIVITY',
        actions: [
          IconButton(
              tooltip: 'Refresh',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white))
        ],
      );
}
