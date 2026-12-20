import '../shared/workspace_card_motion.dart';
import '../../theme/lotus_tokens.dart';
import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../logic/dashboard/daily_counter/daily_counter_logic.dart';
import '../../models/dashboard/daily_counter_model.dart';
import '../../theme/dashboard/daily_counter/daily_counter_theme.dart';
part 'daily_counter_card_metal_activity.dart';
part 'daily_counter_card_balances.dart';

class DailyCounterCard extends StatefulWidget {
  final DailyCounterLogic Function()? createLogic;
  const DailyCounterCard({super.key, this.createLogic});

  @override
  State<DailyCounterCard> createState() => _DailyCounterCardState();
}

class _DailyCounterCardState extends State<DailyCounterCard> {
  late final DailyCounterLogic _logic;

  @override
  void initState() {
    super.initState();
    _logic = widget.createLogic?.call() ?? DailyCounterLogic();
    _logic.init();
  }

  @override
  void dispose() {
    _logic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        decoration: DashboardPalette.panel,
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<DailyCounterModel>(
          stream: _logic.dataStream,
          initialData: _logic.initialData,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Daily activity could not be loaded',
                  style: TextStyle(color: DailyCounterColors.dueAccent));
            }
            final data = snapshot.data ?? _logic.initialData;
            if (data.isLoading) return _buildShimmer();
            return _buildContent(data);
          },
        ));
  }

  Widget _buildContent(DailyCounterModel data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHeader(data.dateStr),
        const SizedBox(height: 6),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 800;
            if (isNarrow) {
              return Column(children: [
                _buildMetalMovementGroup(data.metalMovement,
                    stack: constraints.maxWidth < 385),
                const SizedBox(height: 12),
                _buildFinanceDueGroup(data.financeDue,
                    stack: constraints.maxWidth < 385),
              ]);
            }
            return IntrinsicHeight(
                child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildMetalMovementGroup(data.metalMovement)),
                const SizedBox(width: 14),
                Expanded(child: _buildFinanceDueGroup(data.financeDue)),
              ],
            ));
          },
        ),
      ],
    );
  }

  Widget _buildHeader(String dateStr) => SizedBox(
      width: double.infinity,
      child: Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(DailyCounterIcons.header,
                  color: DashboardPalette.gold, size: 20),
              SizedBox(width: 9),
              Flexible(
                  child: Text('Daily counter activity',
                      style: DashboardPalette.section)),
            ]),
            Text(dateStr, style: DashboardPalette.caption),
          ]));
  Widget _buildShimmer() {
    return Shimmer.fromColors(
      enabled: !MediaQuery.disableAnimationsOf(context),
      baseColor: DailyCounterColors.shimmerBase,
      highlightColor: DailyCounterColors.shimmerHighlight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            _sBox(36, 36, r: 10),
            const SizedBox(width: 10),
            Expanded(child: _sBox(200, 14)),
            _sBox(90, 26, r: 20),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: _sBox(double.infinity, 160, r: 16)),
            const SizedBox(width: 14),
            Expanded(child: _sBox(double.infinity, 160, r: 16)),
          ]),
        ],
      ),
    );
  }

  Widget _sBox(double w, double h, {double r = 6}) {
    return Container(
      width: w == double.infinity ? null : w,
      height: h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(r),
      ),
    );
  }
}
