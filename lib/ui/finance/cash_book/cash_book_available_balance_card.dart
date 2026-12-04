import 'package:flutter/material.dart';

import '../../../logic/finance/cash_book/cash_book_dashboard_controller.dart';
import 'cash_book_design.dart';

class CashBookAvailableBalanceCard extends StatelessWidget {
  const CashBookAvailableBalanceCard({super.key, required this.controller});

  final CashBookDashboardController controller;

  @override
  Widget build(BuildContext context) => CashBookSurface(
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(children: [
                Icon(Icons.account_balance_wallet_rounded,
                    color: CashBookDesign.gold),
                SizedBox(width: 9),
                Expanded(
                  child: Text('Total Available Balance',
                      style: TextStyle(
                          color: CashBookDesign.ink,
                          fontWeight: FontWeight.w800)),
                ),
              ]),
              const SizedBox(height: 9),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(_amount(controller.totalAvailableBalance),
                    style: const TextStyle(
                        color: CashBookDesign.ink,
                        fontSize: 26,
                        fontWeight: FontWeight.w900)),
              ),
              const Divider(height: 22),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4D7),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: const Color(0xFFE8C873)),
                ),
                child: _line('Cash', controller.currentCashBalance,
                    emphasized: true),
              ),
              const SizedBox(height: 7),
              _line('Bank', controller.bankBalance),
              if (controller.unassignedDigitalBalance case final amount?)
                if (amount.abs() > 0.005) ...[
                  const SizedBox(height: 7),
                  _line('Unassigned digital', amount),
                ],
              if (controller.balanceError case final message?) ...[
                const SizedBox(height: 8),
                Text(message,
                    style: const TextStyle(
                        color: CashBookDesign.red,
                        fontWeight: FontWeight.w700)),
                TextButton(
                    onPressed: controller.retry,
                    child: const Text('Retry balance')),
              ],
            ],
          ),
        ),
      );

  static String _amount(double? value) =>
      value == null ? '—' : CashBookDesign.money(value);

  Widget _line(String label, double? amount, {bool emphasized = false}) => Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                    color: CashBookDesign.ink,
                    fontWeight:
                        emphasized ? FontWeight.w800 : FontWeight.w700)),
          ),
          Text(_amount(amount),
              style: TextStyle(
                  color: CashBookDesign.ink,
                  fontWeight: emphasized ? FontWeight.w900 : FontWeight.w700)),
        ],
      );
}
