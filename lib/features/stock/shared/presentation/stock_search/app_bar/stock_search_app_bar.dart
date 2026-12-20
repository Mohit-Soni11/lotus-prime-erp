part of '../stock_search_screen.dart';

class _StockSearchAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const _StockSearchAppBar({
    required this.onBack,
    required this.onRefresh,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: Icons.manage_search_rounded,
        title: 'STOCK SEARCH CENTER',
        actions: [
          IconButton(
              tooltip: 'Refresh',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white))
        ],
      );
}
