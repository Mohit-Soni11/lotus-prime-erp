import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';
import '../../logic/dashboard/bill_card/bill_card_logic.dart';
import '../../logic/dashboard/bill_card/bill_card_strings.dart';
import '../../models/dashboard/bill_stats_model.dart';
import 'dashboard_metric.dart';

class BillGeneratedCard extends StatefulWidget {
  final BillCardLogic Function()? createLogic;
  const BillGeneratedCard({super.key, this.createLogic, this.onTap});
  final VoidCallback? onTap;
  @override
  State<BillGeneratedCard> createState() => _BillGeneratedCardState();
}

class _BillGeneratedCardState extends State<BillGeneratedCard> {
  late final _logic = widget.createLogic?.call() ?? BillCardLogic();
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
  Widget build(BuildContext context) => StreamBuilder<BillStatsModel>(
      stream: _logic.statsStream,
      initialData: _logic.initialData,
      builder: (context, snapshot) {
        final data = snapshot.data ?? _logic.initialData;
        return DashboardMetric(
            icon: Icons.receipt_long_outlined,
            tone: MetricTone.sky,
            label: BillCardStrings.title,
            value: data.count,
            detail: BillCardStrings.subTitlePrefix +
                data.totalRevenue.replaceAll('\u20b9 ', '\u20b9\u00a0'),
            onTap: widget.onTap,
            loading: data.count == "--");
      });
}
