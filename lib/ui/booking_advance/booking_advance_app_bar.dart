import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';

import 'package:flutter/material.dart';
import '../../../theme/booking_advance/booking_advance_theme.dart';

class BookingAdvanceAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback onBack;
  final String title;

  const BookingAdvanceAppBar({
    super.key,
    required this.onBack,
    this.title = BookingAdvanceStrings.appBarTitle,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: BookingAdvanceIcons.moduleIcon,
        title: title,
      );
}
