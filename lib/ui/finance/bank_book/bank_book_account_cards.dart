import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../logic/finance/bank_book/bank_book_controller.dart';
import '../../../models/finance/bank_book/bank_account_model.dart';
import '../../../theme/finance/bank_book/bank_book_theme.dart';
import 'bank_book_surface.dart';

const _ink = BankBookColors.textPrimary;
const _muted = BankBookColors.textPrimary;
const _gold = Color(0xFFB98600);
const _line = BankBookColors.bodyBorder;

class BankBookAccountCards extends StatelessWidget {
  const BankBookAccountCards({super.key, required this.controller});

  final BankBookController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.accountsLoading) {
      return const SizedBox(
        height: 176,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final accounts = controller.accounts;
    if (accounts.isEmpty) {
      return const BankBookSurface(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('No active bank accounts',
                  style: TextStyle(
                      color: _ink, fontSize: 17, fontWeight: FontWeight.w800)),
              SizedBox(height: 5),
              Text(
                  'Add accounts in Shop Profile → Banking to start recording digital payments.',
                  style: TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );
    }
    return LayoutBuilder(builder: (context, constraints) {
      final visibleCount = math.min(accounts.length, 3);
      final width = math.max(270.0,
          (constraints.maxWidth - 12 * (visibleCount - 1)) / visibleCount);
      return SizedBox(
        height: 182,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: accounts.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, index) => SizedBox(
            width: width,
            child: _AccountCard(
              account: accounts[index],
              controller: controller,
            ),
          ),
        ),
      );
    });
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account, required this.controller});

  final BankAccountModel account;
  final BankBookController controller;

  @override
  Widget build(BuildContext context) {
    final selected = controller.selectedAccount?.id == account.id;
    final movement = controller.movementForAccount(account.id);
    return BankBookSurface(
      highlighted: selected,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => controller.selectAccount(account),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFFFE8A6)
                        : const Color(0xFFF2F5F9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.account_balance_rounded,
                      color: selected ? _gold : BankBookColors.shellPanel),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(account.bankName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                      Text(
                          account.holderName?.trim().isNotEmpty == true
                              ? account.holderName!
                              : account.accountName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _muted,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.chevron_right_rounded,
                  color: selected ? _gold : _muted,
                  size: 21,
                ),
              ]),
              const SizedBox(height: 8),
              Text(account.accountNumberMasked,
                  style: const TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(account.currentBalanceFormatted,
                    style: const TextStyle(
                        color: _ink,
                        fontSize: 24,
                        fontWeight: FontWeight.w900)),
              ),
              const Spacer(),
              const Divider(height: 1, color: _line),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: Text(
                    'Credits ${BankAccountModel.formatAmount(movement.credits)}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _ink, fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Debits ${BankAccountModel.formatAmount(movement.debits)}',
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                        color: _ink, fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
