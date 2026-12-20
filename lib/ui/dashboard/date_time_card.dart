import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/logic/dashboard/date_card/date_card_logic.dart';
import 'dashboard_metric.dart';

class DateAndTimeCard extends StatefulWidget {
  const DateAndTimeCard({super.key, this.onTap});
  final VoidCallback? onTap;
  @override
  State<DateAndTimeCard> createState() => _DateAndTimeCardState();
}

class _DateAndTimeCardState extends State<DateAndTimeCard> {
  final _logic = DateCardLogic();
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
  Widget build(BuildContext context) => StreamBuilder<DateCardModel>(
      stream: _logic.timeStream,
      initialData: _logic.initialData,
      builder: (context, snapshot) {
        final data = snapshot.data ?? _logic.initialData;
        return DashboardMetric(
            icon: Icons.schedule_rounded,
            tone: MetricTone.honey,
            label: data.day,
            value: data.time,
            detail: data.date,
            onTap: widget.onTap,
            loading: data.time == "--:--");
      });
}
