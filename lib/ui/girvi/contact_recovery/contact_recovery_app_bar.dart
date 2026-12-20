import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../theme/girvi/girvi_theme.dart';
import '../shared/girvi_shared_widgets.dart';

class ContactRecoveryAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback onBack;

  const ContactRecoveryAppBar({
    super.key,
    required this.onBack,
  });

  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);

  @override
  Widget build(BuildContext context) {
    return GirviAppBar(
      screenTitle: GirviStrings.noticeTitle,
      screenSubtitle: GirviStrings.noticeSub,
      moduleIcon: GirviIcons.warning,
      onBack: onBack,
    );
  }
}
