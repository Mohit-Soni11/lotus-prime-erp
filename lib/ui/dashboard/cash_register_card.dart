import '../shared/workspace_card_motion.dart';
import '../../theme/lotus_tokens.dart';
import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../logic/dashboard/cash_register/cash_register_logic.dart';
import '../../models/dashboard/cash_register_model.dart';
import '../../theme/dashboard/cash_register/cash_register_theme.dart';
import '../../constants/app_routes.dart';
part 'cash_register_card_decoration.dart';

class CashRegisterCard extends StatefulWidget {
  final CashRegisterLogic Function()? createLogic;
  final Function(String routeId) onNavigate;
  final CashRegisterLogic? logic;

  const CashRegisterCard({
    super.key,
    this.createLogic,
    required this.onNavigate,
    this.logic,
  });

  @override
  State<CashRegisterCard> createState() => _CashRegisterCardState();
}

class _CashRegisterCardState extends State<CashRegisterCard> {
  late final CashRegisterLogic _logic;

  @override
  void initState() {
    super.initState();
    _logic = widget.logic ?? widget.createLogic?.call() ?? CashRegisterLogic();
    _logic.init();
  }

  @override
  void dispose() {
    if (widget.logic == null) _logic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        decoration: DashboardPalette.panel,
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<CashRegisterModel>(
          stream: _logic.dataStream,
          initialData: _logic.initialData,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Cash register could not be loaded',
                  style: TextStyle(color: CashRegisterColors.paidAccent));
            }
            final data = snapshot.data ?? _logic.initialData;
            if (data.isLoading) return _buildShimmer();
            return _buildContent(data);
          },
        ));
  }

  Widget _buildContent(CashRegisterModel data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHeader(),
        const SizedBox(height: 6),
        Container(
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                CashRegisterColors.accentGold.withValues(alpha: 0.0),
                CashRegisterColors.accentGold.withValues(alpha: 0.4),
                CashRegisterColors.accentGold.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        WorkspaceCardMotion(
            radius: LotusLayout.radius,
            accent: DashboardPalette.gold,
            child: _buildOpeningBalance(data.openingBalanceStr)),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, constraints) {
          if (constraints.maxWidth < 400) {
            return Column(children: [
              WorkspaceCardMotion(
                  radius: LotusLayout.radius,
                  accent: DashboardPalette.teal,
                  child: _buildReceivedBlock(data.moneyInStr)),
              const SizedBox(height: 12),
              WorkspaceCardMotion(
                  radius: LotusLayout.radius,
                  accent: DashboardPalette.coral,
                  child: _buildPaidBlock(data.moneyOutStr)),
            ]);
          }
          return Row(children: [
            Expanded(
                child: WorkspaceCardMotion(
                    radius: LotusLayout.radius,
                    accent: DashboardPalette.teal,
                    child: _buildReceivedBlock(data.moneyInStr))),
            const SizedBox(width: 12),
            Expanded(
                child: WorkspaceCardMotion(
                    radius: LotusLayout.radius,
                    accent: DashboardPalette.coral,
                    child: _buildPaidBlock(data.moneyOutStr))),
          ]);
        }),
        const SizedBox(height: 16),
        WorkspaceCardMotion(
            radius: LotusLayout.radius,
            accent: DashboardPalette.gold,
            child: _buildNetCashFooter(data.closingBalanceStr)),
      ],
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: CashRegisterColors.accentGold.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: CashRegisterColors.accentGold.withValues(alpha: 0.25)),
          ),
          child: Center(
            child: ShaderMask(
              shaderCallback: (b) =>
                  CashRegisterColors.goldGradient.createShader(b),
              child: const Icon(CashRegisterIcons.header,
                  size: 18, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShaderMask(
                shaderCallback: (b) =>
                    CashRegisterColors.goldGradient.createShader(b),
                child: const Text('CASH & BANK',
                    style: CashRegisterStyles.headerTitleStyle),
              ),
              const Text("Today's Day Book Balance",
                  style: CashRegisterStyles.headerSubStyle),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'View Day Book Report',
          onPressed: () => widget.onNavigate(AppRoutes.dayBookRoute),
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          padding: EdgeInsets.zero,
          style: IconButton.styleFrom(
            backgroundColor: CashRegisterColors.reportIconBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side:
                  const BorderSide(color: CashRegisterColors.reportIconBorder),
            ),
          ),
          icon: const Icon(
            CashRegisterIcons.report,
            size: 18,
            color: CashRegisterColors.reportIconColor,
          ),
        ),
      ],
    );
  }

  Widget _buildOpeningBalance(String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: CashRegisterStyles.openingDecoration,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final amountWidget = AnimatedSwitcher(
            duration: LotusLayout.transition(context, milliseconds: 400),
            child: Text(amount,
                key: ValueKey(amount),
                style: CashRegisterStyles.openingAmountStyle),
          );
          const label = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CashRegisterIcons.opening,
                  size: 16, color: CashRegisterColors.openingIcon),
              SizedBox(width: 8),
              Flexible(
                child: Text('Opening Balance',
                    style: CashRegisterStyles.openingLabelStyle),
              ),
            ],
          );
          if (constraints.maxWidth < 330) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                label,
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(fit: BoxFit.scaleDown, child: amountWidget),
                ),
              ],
            );
          }
          return Row(
            children: [
              const Expanded(child: label),
              Flexible(
                child: FittedBox(fit: BoxFit.scaleDown, child: amountWidget),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildReceivedBlock(String amount) {
    return Container(
      padding: CashRegisterStyles.blockPadding,
      decoration: CashRegisterStyles.receivedDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(CashRegisterIcons.received,
                size: 14, color: CashRegisterColors.receivedAccent),
            const SizedBox(width: 5),
            Flexible(
                child: const Text(
              'Money In',
              style: CashRegisterStyles.blockLabelStyle,
            ).withColor(CashRegisterColors.receivedAccent)),
          ]),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedSwitcher(
                duration: LotusLayout.transition(context, milliseconds: 400),
                child: Text(amount,
                    key: ValueKey(amount),
                    style: CashRegisterStyles.blockAmountStyle
                        .copyWith(color: CashRegisterColors.receivedText)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaidBlock(String amount) {
    return Container(
      padding: CashRegisterStyles.blockPadding,
      decoration: CashRegisterStyles.paidDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(CashRegisterIcons.paid,
                size: 14, color: CashRegisterColors.paidAccent),
            const SizedBox(width: 5),
            Flexible(
                child: const Text(
              'Money Out',
              style: CashRegisterStyles.blockLabelStyle,
            ).withColor(CashRegisterColors.paidAccent)),
          ]),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedSwitcher(
                duration: LotusLayout.transition(context, milliseconds: 400),
                child: Text(amount,
                    key: ValueKey(amount),
                    style: CashRegisterStyles.blockAmountStyle
                        .copyWith(color: CashRegisterColors.paidText)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetCashFooter(String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: CashRegisterStyles.footerDecoration,
      child: Row(
        children: [
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Closing Balance',
                  style: CashRegisterStyles.footerLabelStyle),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: AnimatedSwitcher(
                  duration: LotusLayout.transition(context, milliseconds: 350),
                  child: Text(amount,
                      key: ValueKey(amount),
                      style: CashRegisterStyles.footerAmountStyle),
                ),
              ),
            ],
          )),
          const SizedBox(width: 12),
          Tooltip(
            message: 'Synced with Day Book',
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFF0B5CAD).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(CashRegisterIcons.net,
                  size: 23, color: Color(0xFF0B5CAD)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmer() {
    return Shimmer.fromColors(
      enabled: !MediaQuery.disableAnimationsOf(context),
      baseColor: CashRegisterColors.shimmerBase,
      highlightColor: CashRegisterColors.shimmerHighlight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            _sBox(36, 36, r: 10),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _sBox(120, 12),
              const SizedBox(height: 4),
              _sBox(80, 10),
            ]),
            const Spacer(),
            _sBox(36, 36, r: 10),
          ]),
          const SizedBox(height: 20),
          _sBox(double.infinity, 46, r: 12),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _sBox(double.infinity, 70, r: 12)),
            const SizedBox(width: 12),
            Expanded(child: _sBox(double.infinity, 70, r: 12)),
          ]),
          const SizedBox(height: 16),
          _sBox(double.infinity, 58, r: 16),
        ],
      ),
    );
  }

  Widget _sBox(double w, double h, {double r = 6}) => Container(
        width: w == double.infinity ? null : w,
        height: h,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(r),
        ),
      );
}
