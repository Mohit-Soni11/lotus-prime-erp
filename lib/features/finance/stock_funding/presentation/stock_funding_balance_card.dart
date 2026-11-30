import 'package:flutter/material.dart';

import '../../../../models/finance/expense/expense_model.dart';
import '../domain/stock_funding_models.dart';

class StockFundingBalanceCard extends StatelessWidget {
  const StockFundingBalanceCard({
    super.key,
    required this.balance,
    required this.amount,
  });

  final StockFundingBalance balance;
  final double amount;

  @override
  Widget build(BuildContext context) {
    final afterPayment = balance.total - amount;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D7),
        border: Border.all(color: const Color(0xFFE5C56A)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _line('Available business balance', balance.total),
        const Divider(height: 17),
        _line('After this payment', afterPayment,
            color: afterPayment < 0 ? const Color(0xFFB42318) : null),
      ]),
    );
  }

  Widget _line(String label, double amount, {Color? color}) => Row(children: [
        Expanded(
          child: Text(label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color ?? const Color(0xFF111827),
              )),
        ),
        Text(ExpenseModel.formatAmount(amount),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color ?? const Color(0xFF111827),
            )),
      ]);
}
