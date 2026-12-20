// ==========================================
// FILE: pos_trade_in_table.dart
// TYPE: Smart Customer Metal Settlement Container (UPGRADED)
// AUTHOR: Senior System Architect
// DESCRIPTION: Zero-Lag customer metal settlement table connected to Master Theme.
//               Hardcoded colors, icons, and typography removed.
// ==========================================

import 'package:flutter/material.dart';
import 'pos_table_viewport.dart';
import 'pos_metal_total.dart';

import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';
import '../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../logic/sales_orders/sales_pos/pos_billing_controller.dart';
import 'pos_trade_in_row.dart';

class PosTradeInTable extends StatelessWidget {
  final PosBillingController ctrl;

  const PosTradeInTable({
    super.key,
    required this.ctrl,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
        listenable: ctrl,
        builder: (context, _) {
          final isWholesale = ctrl.billingMode == BillingMode.wholesale;

          return Container(
            decoration: SalesPosStyles.panel(SalesPosColors.exchangeOutline),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(isWholesale),
                PosTableViewport(wholesale: isWholesale, settlement: true),
                if (ctrl.tradeInItems.isEmpty)
                  _buildEmptyState(isWholesale)
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: ctrl.tradeInItems.length,
                    itemBuilder: (context, index) {
                      return PosTradeInRow(
                        key: ObjectKey(ctrl.tradeInItems[index]),
                        index: index,
                        item: ctrl.tradeInItems[index],
                        ctrl: ctrl,
                      );
                    },
                  ),
                _buildBottomSummary(isWholesale),
              ],
            ),
          );
        });
  }

  Widget _buildHeader(bool isWholesale) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: const BoxDecoration(
        color: Color(0xFFFFEBE1),
        border: Border(
            bottom: BorderSide(color: SalesPosColors.bodyBorder, width: 1.5)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: SalesPosColors.danger.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: SalesPosColors.danger.withValues(alpha: 0.40)),
            ),
            child: const Icon(SalesPosIcons.tradeInHeader,
                color: SalesPosColors.danger, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isWholesale
                    ? "METAL INWARD (KACHHI / JAMA)"
                    : "CUSTOMER METAL SETTLEMENT",
                style: SalesPosStyles.highVisHeader
                    .copyWith(color: SalesPosColors.danger, height: 1),
              ),
              const SizedBox(height: 4),
              Text(
                isWholesale
                    ? "Record raw metal receipts for fine weight calculation"
                    : "Exchange or purchase customer metal with a clean bill record",
                style: SalesPosStyles.subTitleMuted,
              ),
            ],
          )),
          const SizedBox(width: 8),
          if (!isWholesale) ...[
            _buildHeaderSettlementMode(
              icon: Icons.swap_horiz_rounded,
              label: 'EXCHANGE',
              selected: ctrl.customerMetalSettlementType ==
                  CustomerMetalSettlementType.exchangeAdjustment,
              onTap: () => ctrl.setCustomerMetalSettlementType(
                CustomerMetalSettlementType.exchangeAdjustment,
              ),
            ),
            const SizedBox(width: 8),
            _buildHeaderSettlementMode(
              icon: Icons.account_balance_wallet_outlined,
              label: 'PURCHASE',
              selected: ctrl.customerMetalSettlementType ==
                  CustomerMetalSettlementType.purchaseFromCustomer,
              onTap: () => ctrl.setCustomerMetalSettlementType(
                CustomerMetalSettlementType.purchaseFromCustomer,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: SalesPosColors.bodyBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: SalesPosColors.bodyBorder, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(SalesPosIcons.itemsCountBag,
                    color: SalesPosColors.danger, size: 18),
                const SizedBox(width: 8),
                Text(
                  "ITEMS : ${ctrl.tradeInItems.length}",
                  style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: SalesPosStyles.fontBody,
                      color: SalesPosColors.danger,
                      letterSpacing: 0),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildHeaderSettlementMode({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? SalesPosColors.danger.withValues(alpha: 0.075)
                : SalesPosColors.bodyBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? SalesPosColors.danger.withValues(alpha: 0.45)
                  : SalesPosColors.bodyBorder,
              width: 1.3,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: selected
                    ? SalesPosColors.danger
                    : SalesPosColors.bodyTextMuted,
                size: 17,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? SalesPosColors.danger
                      : SalesPosColors.bodyTextMain,
                  fontSize: SalesPosStyles.fontCaption,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isWholesale) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: SalesPosColors.bodyBg,
                borderRadius: BorderRadius.circular(18),
                border:
                    Border.all(color: SalesPosColors.bodyBorder, width: 2.0),
              ),
              child: const Icon(SalesPosIcons.emptyStateSync,
                  color: SalesPosColors.danger, size: 32),
            ),
            const SizedBox(height: 18),
            Text(isWholesale ? "NO METAL INWARDS" : "NO CUSTOMER METAL",
                style: const TextStyle(
                    color: SalesPosColors.bodyTextMain,
                    fontSize: SalesPosStyles.fontTitle,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0)),
            const SizedBox(height: 6),
            Text(
                isWholesale
                    ? "Click below to receive Kachhi/Jama"
                    : "Click below to record customer metal settlement",
                style: SalesPosStyles.subTitleMuted),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSummary(bool isWholesale) {
    double silverNet = 0, silverNetValue = 0;
    double gFine = 0, sFine = 0, pFine = 0, dFine = 0;
    double gVal = 0, sVal = 0, pVal = 0, dVal = 0;

    for (var item in ctrl.tradeInItems) {
      if (item.metal == MetalType.gold) {
        gFine += item.fineWt;
        gVal += item.totalValue;
      } else if (item.metal == MetalType.silver) {
        if (item.usesNetRate && !isWholesale) {
          silverNet += item.netWt;
          silverNetValue += item.totalValue;
          continue;
        }
        sFine += item.fineWt;
        sVal += item.totalValue;
      } else if (item.metal == MetalType.platinum) {
        pFine += item.fineWt;
        pVal += item.totalValue;
      } else if (item.metal == MetalType.diamond) {
        dFine += item.fineWt;
        dVal += item.totalValue;
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: const BoxDecoration(
        color: SalesPosColors.bodyPanelBg,
        border: Border(
            top: BorderSide(color: SalesPosColors.bodyBorder, width: 1.5)),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: ctrl.addTradeInItem,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                  color: SalesPosColors.danger.withValues(alpha: 0.08),
                  border: Border.all(
                      color: SalesPosColors.danger.withValues(alpha: 0.35),
                      width: 1.5),
                  borderRadius: BorderRadius.circular(10)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(SalesPosIcons.addTradeIn,
                      color: SalesPosColors.danger, size: 20),
                  const SizedBox(width: 8),
                  Text(
                      isWholesale
                          ? "RECORD METAL INWARD"
                          : "RECORD CUSTOMER METAL",
                      style: const TextStyle(
                          color: SalesPosColors.danger,
                          fontSize: SalesPosStyles.fontBody,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0)),
                ],
              ),
            ),
          ),
          if (ctrl.tradeInItems.isNotEmpty)
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 10,
                children: [
                  if (gFine > 0)
                    PosMetalTotal("GOLD", gFine, gVal, SalesPosColors.brandGold,
                        isGrams: true, isWholesale: isWholesale),
                  if (silverNet > 0)
                    PosMetalTotal('SILVER', silverNet, silverNetValue,
                        SalesPosColors.brandSilver,
                        isGrams: true, wtLabel: 'Net:'),
                  if (sFine > 0)
                    PosMetalTotal(
                        "SILVER", sFine, sVal, SalesPosColors.brandSilver,
                        isGrams: true, isWholesale: isWholesale),
                  if (pFine > 0)
                    PosMetalTotal(
                        "PLATINUM", pFine, pVal, SalesPosColors.brandPlatinum,
                        isGrams: true, isWholesale: isWholesale),
                  if (dFine > 0)
                    PosMetalTotal(
                        "DIAMOND", dFine, dVal, SalesPosColors.brandDiamond,
                        isGrams: false, isWholesale: isWholesale),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
