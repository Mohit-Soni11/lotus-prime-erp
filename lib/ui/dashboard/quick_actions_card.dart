import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';

import '../../logic/dashboard/quick_actions/quick_actions_logic.dart';
import 'quick_actions/quick_action_popup_sheet.dart';
import '../../../models/dashboard/quick_action_item_model.dart';
import '../../theme/lotus_tokens.dart';

class QuickActionsCard extends StatefulWidget {
  final Function(String routeId) onNavigate;

  const QuickActionsCard({
    super.key,
    required this.onNavigate,
  });

  @override
  State<QuickActionsCard> createState() => _QuickActionsCardState();
}

class _QuickActionsCardState extends State<QuickActionsCard> {
  final _logic = QuickActionsLogic();
  @override
  void dispose() {
    _logic.dispose();
    super.dispose();
  }

  Future<void> _showPopup(QuickActionItemModel item) async {
    final options = _logic.getPopupOptions(item.id);
    final title = _logic.getPopupTitle(item.id);

    final routeId = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (sheetContext) => QuickActionPopupSheet(
        title: title,
        accentColor: item.accentColor,
        options: options,
        onOptionTap: (selectedRouteId) =>
            Navigator.of(sheetContext).pop(selectedRouteId),
      ),
    );
    if (mounted && routeId != null) widget.onNavigate(routeId);
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: DashboardPalette.panel,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Quick actions', style: DashboardPalette.section),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, box) {
            final columns = box.maxWidth >= 560
                ? 4
                : box.maxWidth >= 236
                    ? 2
                    : 1;
            final width = (box.maxWidth - 10 * (columns - 1)) / columns;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (final item in QuickActionsLogic.actions)
                SizedBox(
                    width: width,
                    child: Material(
                        color: Color.alphaBlend(
                            item.accentColor.withValues(alpha: 0.11),
                            DashboardPalette.surface),
                        borderRadius: LotusLayout.radius,
                        child: InkWell(
                          key: ValueKey('quick-action-${item.id}'),
                          borderRadius: LotusLayout.radius,
                          onTap: () {
                            if (item.hasPopup) {
                              _showPopup(item);
                            } else {
                              widget.onNavigate(item.routeId);
                            }
                          },
                          child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      Icon(item.icon,
                                          size: 21,
                                          color: Color.lerp(item.accentColor,
                                              DashboardPalette.ink, 0.42)),
                                      const Spacer(),
                                      Icon(
                                          item.hasPopup
                                              ? Icons.expand_more_rounded
                                              : Icons.north_east_rounded,
                                          size: 16,
                                          color: DashboardPalette.secondary),
                                    ]),
                                    const SizedBox(height: 10),
                                    FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(item.label,
                                            style: LotusType.label.copyWith(
                                                color: DashboardPalette.ink))),
                                  ])),
                        ))),
            ]);
          }),
        ]),
      );
}
