import '../shared/workspace_card_motion.dart';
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
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final gap = box.hasBoundedHeight ? 14.0 : 10.0;
        const actions = QuickActionsLogic.actions;
        final columns = !box.hasBoundedHeight && box.maxWidth >= 590 ? 4 : 2;
        final rows = (actions.length / columns).ceil();
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final header = 34.0 * scale.clamp(1, 2);
        final height = box.hasBoundedHeight
            ? (box.maxHeight - 36 - header - (rows - 1) * gap) / rows
            : 86.0;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: DashboardPalette.panel,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                    height: header,
                    child: const Align(
                        alignment: Alignment.topLeft,
                        child: Text('Quick actions',
                            style: DashboardPalette.section))),
                for (var i = 0; i < actions.length; i += columns) ...[
                  if (i > 0) SizedBox(height: gap),
                  SizedBox(
                      height: height,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var j = i;
                                j < i + columns && j < actions.length;
                                j++) ...[
                              if (j > i) SizedBox(width: gap),
                              Expanded(child: _action(actions[j], height))
                            ]
                          ])),
                ]
              ]),
        );
      });
  Widget _action(QuickActionItemModel item, double height) {
    final accent = Color.lerp(item.accentColor, DashboardPalette.ink, .44)!;
    final tall = height >= 100;
    return WorkspaceCardMotion(
        radius: LotusLayout.radius,
        accent: accent,
        child: Material(
            color: Color.alphaBlend(item.accentColor.withValues(alpha: .15),
                DashboardPalette.surface),
            shape: RoundedRectangleBorder(
                borderRadius: LotusLayout.radius,
                side: BorderSide(
                    color: accent.withValues(alpha: .62), width: 1.2)),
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
                padding: EdgeInsets.symmetric(
                    horizontal: 10, vertical: tall ? 14 : 9),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Row(children: [
                        Icon(item.icon, size: tall ? 29 : 22, color: accent),
                        const Spacer(),
                        Icon(
                            item.hasPopup
                                ? Icons.expand_more_rounded
                                : Icons.north_east_rounded,
                            size: 19,
                            color: DashboardPalette.ink),
                      ]),
                      const SizedBox(height: 4),
                      Flexible(
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(item.label,
                                  style: DashboardPalette.body
                                      .copyWith(fontSize: tall ? 16 : 14)))),
                    ]),
              ),
            )));
  }
}
