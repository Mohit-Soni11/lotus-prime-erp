// =============================================================================
// FILE        : cash_register_card.dart
// MODULE      : Dashboard / Cash Register
// LAYER       : UI
// DESCRIPTION : Python "totals_card" ka Flutter premium version.
//
//               LAYOUT:
//               â”Œâ”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”
//               â”‚ ðŸ§ CASH REGISTER    Today's Summary  [ðŸ“‹]    â”‚
//               â”‚ â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€  â”‚
//               â”‚ Opening Balance                    â‚¹ 5,000   â”‚
//               â”‚ â”Œâ”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â” â”Œâ”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”   â”‚
//               â”‚ â”‚ â†‘ Received       â”‚ â”‚ â†“ Paid / Out     â”‚   â”‚
//               â”‚ â”‚ â‚¹ 44,000         â”‚ â”‚ â‚¹ 18,200         â”‚   â”‚
//               â”‚ â””â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”˜ â””â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”˜   â”‚
//               â”‚ â”Œâ”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â” â”‚
//               â”‚ â”‚  Net Cash In Drawer        â‚¹25,800  âœ“   â”‚ â”‚
//               â”‚ â””â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”˜ â”‚
//               â””â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”˜
//
//               REPORT BUTTON (top right):
//               â€¢ Icon: receipt_long_rounded
//               â€¢ Click â†’ dayBookRoute (future report page)
//
//               ANIMATIONS:
//               â€¢ Card slide + fade entry
//               â€¢ Each amount â€” AnimatedSwitcher on data change
//               â€¢ Footer â€” shimmer effect on loading
//               â€¢ Report button â€” scale on press
// =============================================================================

import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../logic/dashboard/cash_register/cash_register_logic.dart';
import '../../models/dashboard/cash_register_model.dart';
import '../../theme/dashboard/cash_register/cash_register_theme.dart';
import '../../constants/app_routes.dart';

class CashRegisterCard extends StatefulWidget {
  final Function(String routeId) onNavigate;
  final CashRegisterLogic? logic;

  const CashRegisterCard({
    super.key,
    required this.onNavigate,
    this.logic,
  });

  @override
  State<CashRegisterCard> createState() => _CashRegisterCardState();
}

class _CashRegisterCardState extends State<CashRegisterCard>
    with SingleTickerProviderStateMixin {
  late final CashRegisterLogic _logic;

  // Entry animation
  late final AnimationController _entryCtrl;
  late final Animation<double> _entrySlide;
  late final Animation<double> _entryFade;

  @override
  void initState() {
    super.initState();
    _logic = widget.logic ?? CashRegisterLogic();
    _logic.init();

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _entrySlide = Tween<double>(begin: 18.0, end: 0.0).animate(
        CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
    _entryFade = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut));

    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted) _entryCtrl.forward();
    });
  }

  @override
  void dispose() {
    if (widget.logic == null) _logic.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  // ==========================================
  // BUILD
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _entryCtrl,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, _entrySlide.value),
        child: Opacity(opacity: _entryFade.value, child: child),
      ),
      child: Container(
        decoration: CashRegisterStyles.cardDecoration,
        child: ClipRRect(
          borderRadius:
              BorderRadius.circular(CashRegisterStyles.cardBorderRadius),
          child: Stack(children: [
            // Ambient glows
            const Positioned.fill(child: _AmbientGlows()),

            Padding(
              padding: CashRegisterStyles.cardPadding,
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
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ==========================================
  // CONTENT
  // ==========================================
  Widget _buildContent(CashRegisterModel data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // â”€â”€ HEADER â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
        _buildHeader(),

        const SizedBox(height: 6),

        // Gold divider line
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

        // â”€â”€ OPENING BALANCE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
        _buildOpeningBalance(data.openingBalanceStr),

        const SizedBox(height: 12),

        // â”€â”€ RECEIVED + PAID BLOCKS â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
        LayoutBuilder(builder: (context, constraints) {
          if (constraints.maxWidth < 400) {
            return Column(children: [
              _buildReceivedBlock(data.moneyInStr),
              const SizedBox(height: 12),
              _buildPaidBlock(data.moneyOutStr),
            ]);
          }
          return Row(children: [
            Expanded(child: _buildReceivedBlock(data.moneyInStr)),
            const SizedBox(width: 12),
            Expanded(child: _buildPaidBlock(data.moneyOutStr)),
          ]);
        }),

        const SizedBox(height: 16),

        // â”€â”€ NET CASH FOOTER â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
        _buildNetCashFooter(data.closingBalanceStr),
      ],
    );
  }

  // â”€â”€ HEADER â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildHeader() {
    return Row(
      children: [
        // Gold icon box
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

        // Title + subtitle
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

  // â”€â”€ OPENING BALANCE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildOpeningBalance(String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: CashRegisterStyles.openingDecoration,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final amountWidget = AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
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

  // â”€â”€ RECEIVED BLOCK â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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
            const Text(
              'Money In',
              style: CashRegisterStyles.blockLabelStyle,
            ).withColor(CashRegisterColors.receivedAccent),
          ]),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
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

  // â”€â”€ PAID BLOCK â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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
            const Text(
              'Money Out',
              style: CashRegisterStyles.blockLabelStyle,
            ).withColor(CashRegisterColors.paidAccent),
          ]),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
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

  // â”€â”€ NET CASH FOOTER â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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
                  duration: const Duration(milliseconds: 350),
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

  // ==========================================
  // SHIMMER
  // ==========================================
  Widget _buildShimmer() {
    return Shimmer.fromColors(
      baseColor: CashRegisterColors.shimmerBase,
      highlightColor: CashRegisterColors.shimmerHighlight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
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

// â”€â”€ Extension for withColor â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
extension _TextExtension on Text {
  Text withColor(Color color) {
    return Text(
      data ?? '',
      key: key,
      style: (style ?? const TextStyle()).copyWith(color: color),
    );
  }
}

// â”€â”€ Ambient Glows â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _AmbientGlows extends StatelessWidget {
  const _AmbientGlows();

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(children: [
        Positioned(
          top: -40,
          right: -30,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: CashRegisterColors.accentGold.withValues(alpha: 0.05),
              boxShadow: [
                BoxShadow(
                  color: CashRegisterColors.accentGold.withValues(alpha: 0.07),
                  blurRadius: 70,
                )
              ],
            ),
          ),
        ),
        Positioned(
          bottom: -20,
          left: -20,
          child: Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: CashRegisterColors.receivedAccent.withValues(alpha: 0.04),
              boxShadow: [
                BoxShadow(
                  color:
                      CashRegisterColors.receivedAccent.withValues(alpha: 0.05),
                  blurRadius: 50,
                )
              ],
            ),
          ),
        ),
      ]),
    );
  }
}
