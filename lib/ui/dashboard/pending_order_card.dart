import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';
import '../../logic/dashboard/pending_card/pending_order_logic.dart';
import '../../models/dashboard/pending_stats_model.dart';
import 'dashboard_metric.dart';

class PendingOrdersCard extends StatefulWidget {
  final PendingOrderLogic Function()? createLogic;
  const PendingOrdersCard({super.key, this.createLogic, this.onTap});
  final VoidCallback? onTap;
  @override
  State<PendingOrdersCard> createState() => _PendingOrdersCardState();
}

class _PendingOrdersCardState extends State<PendingOrdersCard> {
  late final _logic = widget.createLogic?.call() ?? PendingOrderLogic();
  @override
  void initState() {
    super.initState();
    _logic.init();
  }

  @override
  void dispose() {
    _logic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<PendingStatsModel>(
      stream: _logic.statsStream,
      initialData: _logic.initialData,
      builder: (context, snapshot) {
        final data = snapshot.data ?? _logic.initialData;
        return DashboardMetric(
            icon: Icons.pending_actions_rounded,
            tone: MetricTone.peach,
            label: 'Pending Orders',
            value: data.totalCount,
            detail: 'Gold: ${data.goldCount}    Silver: ${data.silverCount}',
            onTap: widget.onTap,
            loading: data.totalCount == "--");
      });
}
