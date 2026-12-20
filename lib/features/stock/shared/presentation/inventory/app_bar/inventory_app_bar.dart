part of '../inventory_screen.dart';

class _InventoryAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;

  const _InventoryAppBar({required this.onBack});
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: InvIcons.moduleIcon,
        title: InvStrings.screenTitle,
      );
}
