import 'package:flutter/material.dart';

import '../../models/finance/bank_book/bank_account_model.dart';
import '../../repositories/finance/bank_book_repository.dart';
import 'bank_account_selection_field.dart';

class ActiveBankAccountPicker extends StatefulWidget {
  const ActiveBankAccountPicker({
    super.key,
    required this.selectedId,
    required this.onSelected,
    this.label = 'Bank account',
    this.accounts,
  });

  final int? selectedId;
  final ValueChanged<int?> onSelected;
  final String label;
  final List<BankAccountModel>? accounts;

  @override
  State<ActiveBankAccountPicker> createState() =>
      _ActiveBankAccountPickerState();
}

class _ActiveBankAccountPickerState extends State<ActiveBankAccountPicker> {
  late final Future<List<BankAccountModel>> _accounts;

  @override
  void initState() {
    super.initState();
    _accounts = widget.accounts == null
        ? BankBookRepository().fetchAccounts()
        : Future.value(widget.accounts);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<BankAccountModel>>(
        future: _accounts,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'Bank accounts could not be loaded.',
              style: TextStyle(color: BankAccountSelectionField.textColor),
            );
          }
          if (!snapshot.hasData) {
            return const LinearProgressIndicator();
          }
          final accounts = snapshot.data!;
          if (accounts.isEmpty) {
            return const Text(
              'Add a bank account in Shop Profile → Banking first.',
              style: TextStyle(color: BankAccountSelectionField.textColor),
            );
          }
          final ids = accounts.map((account) => account.id).toSet();
          return BankAccountSelectionField(
            label: widget.label,
            selectedId:
                ids.contains(widget.selectedId) ? widget.selectedId : null,
            onSelected: widget.onSelected,
            options: [
              for (final account in accounts)
                BankAccountSelectionOption(
                  id: account.id,
                  label:
                      '${account.bankName} · ${account.holderName?.trim().isNotEmpty == true ? account.holderName!.trim() : account.accountName} · ${account.accountNumberMasked}',
                ),
            ],
          );
        },
      );
}
