import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lotus_erp/features/stock/gold/application/gold_stock_controller.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_gold/gold_stock_theme.dart';
import 'package:lotus_erp/theme/stock/add_stock/stock_metal_symbol.dart';
part 'gold_purchase_valuation_card_fields.dart';

class GoldPurchaseValuationCard extends StatelessWidget {
  final GoldStockController ctrl;

  const GoldPurchaseValuationCard({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([ctrl, ctrl.valuation]),
      builder: (context, _) {
        final snapshot = ctrl.valuationSnapshot;
        final valuation = ctrl.valuation;
        final actualFine = ctrl.totalActualFineWeight;
        final valuationFine = ctrl.totalValuationFineWeight;
        final finalAmount = snapshot.totalAmount;

        return _GoldCardShell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _CardHeader(
                title: '4. Purchase Valuation',
                subtitle: 'Rate, fine weight, making and final vendor value.',
              ),
              const Divider(height: 1, color: GoldStockColors.cardBorder),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stacked = constraints.maxWidth < 860;
                        final children = [
                          _RateInput(
                            label: '24K Rate / 10g',
                            controller: valuation.rateCtrl,
                            icon: GoldStockIcons.rateChart,
                            prefixText: 'Rs ',
                            suffixText: '/10g',
                          ),
                          _ReadOnlyMetric(
                            label: 'Rate / Gram',
                            value: _money(valuation.ratePerGram),
                            icon: GoldStockIcons.price,
                            tone: GoldStockColors.paymentPrimary,
                          ),
                          _ReadOnlyMetric(
                            label: 'Making Charges',
                            value: _money(valuation.makingAmount),
                            icon: GoldStockIcons.makingCharges,
                            tone: GoldStockColors.textDark,
                          ),
                          if (ctrl.gstEnabled)
                            _RateInput(
                              label: 'GST Rate',
                              controller: valuation.gstPercentCtrl,
                              icon: Icons.percent_rounded,
                              suffixText: '%',
                            ),
                        ];

                        if (stacked) {
                          return Column(
                            children: [
                              for (var i = 0; i < children.length; i++)
                                Padding(
                                  padding: EdgeInsets.only(
                                    bottom: i == children.length - 1 ? 0 : 10,
                                  ),
                                  child: children[i],
                                ),
                            ],
                          );
                        }

                        return Row(
                          children: [
                            for (var i = 0; i < children.length; i++)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: i == children.length - 1 ? 0 : 12,
                                  ),
                                  child: children[i],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: GoldStockColors.inputBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: GoldStockColors.cardBorder),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final stacked = constraints.maxWidth < 620;
                          final cards = [
                            _SummaryTile(
                              label: 'Actual Fine Total',
                              value: '${actualFine.toStringAsFixed(3)} g',
                              icon: GoldStockIcons.fineWeight,
                              tone: GoldStockColors.success,
                            ),
                            _SummaryTile(
                              label: 'Valuation Fine Total',
                              value: '${valuationFine.toStringAsFixed(3)} g',
                              icon: GoldStockIcons.rateChart,
                              tone: GoldStockColors.brandGold,
                            ),
                            _SummaryTile(
                              label: 'Making Total',
                              value: _money(valuation.makingAmount),
                              icon: GoldStockIcons.makingCharges,
                              tone: GoldStockColors.textDark,
                            ),
                            if (ctrl.gstEnabled)
                              _SummaryTile(
                                label: 'GST Total',
                                value: _money(valuation.gstAmount),
                                icon: Icons.receipt_long_rounded,
                                tone: GoldStockColors.paymentReturn,
                              ),
                            _SummaryTile(
                              label: 'Final Purchase Amount',
                              value: _money(finalAmount),
                              icon: GoldStockIcons.payable,
                              tone: GoldStockColors.paymentPrimary,
                              emphasized: true,
                            ),
                          ];

                          if (stacked) {
                            return Column(
                              children: [
                                for (var i = 0; i < cards.length; i++)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      bottom: i == cards.length - 1 ? 0 : 10,
                                    ),
                                    child: cards[i],
                                  ),
                              ],
                            );
                          }

                          return Row(
                            children: [
                              for (var i = 0; i < cards.length; i++)
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: i == cards.length - 1 ? 0 : 12,
                                    ),
                                    child: cards[i],
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
