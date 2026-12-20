import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';
import '../../logic/dashboard/customer_card/customer_card_logic.dart';
import '../../../models/dashboard/customer_stats_model.dart';
import 'dashboard_metric.dart';

class NewCustomerCard extends StatefulWidget {
  final CustomerCardLogic Function()? createLogic;
  const NewCustomerCard({super.key, this.createLogic, this.onTap});
  final VoidCallback? onTap;
  @override
  State<NewCustomerCard> createState() => _NewCustomerCardState();
}

class _NewCustomerCardState extends State<NewCustomerCard> {
  late final _logic = widget.createLogic?.call() ?? CustomerCardLogic();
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
  Widget build(BuildContext context) => StreamBuilder<CustomerStatsModel>(
      stream: _logic.statsStream,
      initialData: _logic.initialData,
      builder: (context, snapshot) {
        final data = snapshot.data ?? _logic.initialData;
        return DashboardMetric(
            icon: Icons.person_add_alt_rounded,
            tone: MetricTone.mint,
            label: 'New Registrations',
            value: data.count,
            detail: data.status,
            onTap: widget.onTap,
            loading: data.count == "--");
      });
}
