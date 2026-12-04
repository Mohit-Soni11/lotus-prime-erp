import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../logic/finance/bank_book/bank_book_controller.dart';
import '../../../models/finance/bank_book/bank_account_model.dart';
import '../../../repositories/finance/bank_book_repository.dart';
import '../../../theme/finance/bank_book/bank_book_theme.dart';

class BankBookUnassignedMovements extends StatefulWidget {
  const BankBookUnassignedMovements({
    super.key,
    required this.controller,
  });

  final BankBookController controller;

  @override
  State<BankBookUnassignedMovements> createState() =>
      _BankBookUnassignedMovementsState();
}

class _BankBookUnassignedMovementsState
    extends State<BankBookUnassignedMovements> {
  final Map<int, int> _chosenAccounts = {};
  final Set<int> _saving = {};
  int _page = 0;
  static const _pageSize = 20;

  @override
  Widget build(BuildContext context) {
    final movements = widget.controller.unassignedMovements;
    if (movements.isEmpty) return const SizedBox.shrink();
    final pageCount = (movements.length / _pageSize).ceil();
    final currentPage = _page.clamp(0, pageCount - 1);
    final visible = movements.skip(currentPage * _pageSize).take(_pageSize);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BankBookColors.bodyPanel,
        border: Border.all(color: BankBookColors.brandGold),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Account review required · ${movements.length} movements',
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          const Text(
              'These earlier digital entries have no bank account. Check the source record before assigning the account. They are excluded from account balances until assigned.'),
          const SizedBox(height: 12),
          for (final movement in visible) _movementRow(movement),
          if (pageCount > 1)
            Row(children: [
              Text('Page ${currentPage + 1} of $pageCount'),
              const Spacer(),
              IconButton(
                tooltip: 'Previous review page',
                onPressed: currentPage > 0
                    ? () => setState(() => _page = currentPage - 1)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                tooltip: 'Next review page',
                onPressed: currentPage + 1 < pageCount
                    ? () => setState(() => _page = currentPage + 1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ]),
        ],
      ),
    );
  }

  Widget _movementRow(UnassignedBankMovement movement) {
    final selectedId = _chosenAccounts[movement.id];
    final accounts = widget.controller.accounts;
    final amount = BankAccountModel.formatAmount(movement.amount);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          SizedBox(
            width: 130,
            child: Text(DateFormat('d MMM yyyy').format(movement.date)),
          ),
          SizedBox(
            width: 260,
            child: Text(
              '${movement.partyName?.isNotEmpty == true ? movement.partyName : movement.referenceType ?? 'Movement'} · ${movement.referenceId ?? 'No reference'}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: 85, child: Text(movement.paymentMode)),
          SizedBox(width: 145, child: Text('${movement.type} $amount')),
          SizedBox(
            width: 250,
            child: DropdownButtonFormField<int>(
              dropdownColor: Colors.white,
              style: const TextStyle(
                  color: BankBookColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800),
              initialValue: accounts.any((account) => account.id == selectedId)
                  ? selectedId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Verified bank account',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: [
                for (final account in accounts)
                  DropdownMenuItem(
                    value: account.id,
                    child: Text(
                        '${account.bankName} · ${account.accountNumberMasked}',
                        overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (id) => setState(() {
                if (id != null) _chosenAccounts[movement.id] = id;
              }),
            ),
          ),
          FilledButton(
            onPressed: selectedId == null || _saving.contains(movement.id)
                ? null
                : () => _assign(movement, selectedId),
            child: const Text('Assign'),
          ),
        ],
      ),
    );
  }

  Future<void> _assign(UnassignedBankMovement movement, int accountId) async {
    final accounts = widget.controller.accounts;
    final account = accounts.where((item) => item.id == accountId).firstOrNull;
    if (account == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm account assignment'),
        content: Text(
            'Confirm that ${movement.referenceId ?? 'this movement'} for ${BankAccountModel.formatAmount(movement.amount)} belongs to ${account.bankName} (${account.accountNumberMasked}). This changes its ledger balance.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Assign account')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving.add(movement.id));
    try {
      await widget.controller.assignUnassignedMovement(movement, account);
      _chosenAccounts.remove(movement.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bank account assigned.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Account assignment failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving.remove(movement.id));
    }
  }
}
