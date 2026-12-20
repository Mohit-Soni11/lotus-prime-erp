import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:flutter/material.dart';
import '../../../theme/reports/day_book/day_book_theme.dart';

/// Presents the same form content as either a workspace or a compact dialog.
class DayBookFormFrame extends StatelessWidget {
  final bool fullScreen;
  final String title;
  final double dialogWidth;
  final VoidCallback? onBack;
  final Widget child;
  const DayBookFormFrame(
      {super.key,
      required this.fullScreen,
      required this.title,
      required this.dialogWidth,
      required this.child,
      this.onBack});

  @override
  Widget build(BuildContext context) {
    if (fullScreen) {
      return Scaffold(
        backgroundColor: DayBookColors.bodyBg,
        appBar: LotusModuleAppBar(
            onBack: onBack, icon: Icons.menu_book_rounded, title: title),
        body: SafeArea(
            child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: SizedBox.expand(child: child),
        )),
      );
    }
    return Dialog(
      insetPadding: const EdgeInsets.all(18),
      backgroundColor: const Color(0xFFFFFEFC),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: DayBookColors.brandGoldBorder)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: dialogWidth,
            maxHeight: MediaQuery.sizeOf(context).height - 36),
        child: child,
      ),
    );
  }
}
