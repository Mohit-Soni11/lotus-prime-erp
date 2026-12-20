import 'package:flutter/material.dart';

import '../../../logic/finance/due_report/due_report_controller.dart';
import '../../../models/finance/due_report/due_report_model.dart';
import '../../../theme/finance/due_report/due_report_theme.dart';
part 'due_report_bill_panel_table.dart';

class DueReportBillPanel extends StatelessWidget {
  final DueCustomerGroupModel? group;
  final ValueChanged<DueCustomerGroupModel>? onCollectDue;

  const DueReportBillPanel({
    super.key,
    required this.group,
    this.onCollectDue,
  });

  @override
  Widget build(BuildContext context) {
    final selected = group;
    return Container(
      decoration: DueReportStyles.panel(),
      child: selected == null
          ? const _NoSelection()
          : Column(
              children: [
                _CustomerHeader(
                  group: selected,
                  onCollectDue: onCollectDue,
                ),
                const Divider(height: 1, color: DueReportColors.divider),
                Expanded(child: _BillList(group: selected)),
              ],
            ),
    );
  }
}

class _CustomerHeader extends StatelessWidget {
  final DueCustomerGroupModel group;
  final ValueChanged<DueCustomerGroupModel>? onCollectDue;

  const _CustomerHeader({
    required this.group,
    required this.onCollectDue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: DueReportColors.goldSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: DueReportColors.gold.withValues(alpha: 0.2),
                  ),
                ),
                child: const Icon(
                  DueReportIcons.bill,
                  color: DueReportColors.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.customerName,
                      style: DueReportStyles.sectionTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _contactLine(group),
                      style: DueReportStyles.muted,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Total Due',
                  value: DueReportController.formatCompact(group.totalDue),
                  color: DueReportColors.danger,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'Bills',
                  value: group.billCount.toString(),
                  color: DueReportColors.info,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'Overdue',
                  value: group.overdueBillCount.toString(),
                  color: DueReportColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _CollectDueButton(
            enabled: onCollectDue != null,
            onTap: () => onCollectDue?.call(group),
          ),
          if (group.address.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  DueReportIcons.location,
                  size: 15,
                  color: DueReportColors.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    group.address,
                    style: DueReportStyles.muted,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _contactLine(DueCustomerGroupModel group) {
    final city = group.city.trim();
    return city.isEmpty ? group.mobile : '${group.mobile} | $city';
  }
}

class _CollectDueButton extends StatefulWidget {
  final bool enabled;
  final VoidCallback onTap;

  const _CollectDueButton({
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_CollectDueButton> createState() => _CollectDueButtonState();
}

class _CollectDueButtonState extends State<_CollectDueButton> {
  bool _hovered = false;

  void _setHovered(bool value) {
    if (!mounted || _hovered == value) return;
    setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled;
    final bg = _hovered && active
        ? DueReportColors.appBarBg
        : DueReportColors.goldSoft;
    final fg =
        _hovered && active ? DueReportColors.textLight : DueReportColors.gold;

    return MouseRegion(
      cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: GestureDetector(
        onTap: active ? widget.onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: double.infinity,
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? DueReportColors.gold : DueReportColors.border,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(DueReportIcons.collect, size: 18, color: fg),
              const SizedBox(width: 8),
              Text(
                'Collect Due',
                style: DueReportStyles.label.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: DueReportStyles.label.copyWith(fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            value,
            style: DueReportStyles.rowTitle.copyWith(color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
