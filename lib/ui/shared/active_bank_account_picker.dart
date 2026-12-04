import 'package:flutter/material.dart';

import '../../models/finance/bank_book/bank_account_model.dart';
import '../../repositories/finance/bank_book_repository.dart';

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
            return const Text('Bank accounts could not be loaded.');
          }
          if (!snapshot.hasData) {
            return const LinearProgressIndicator();
          }
          final accounts = snapshot.data!;
          if (accounts.isEmpty) {
            return const Text(
                'Add a bank account in Shop Profile → Banking first.');
          }
          final ids = accounts.map((account) => account.id).toSet();
          return DropdownButtonFormField<int>(
            key: ValueKey(widget.selectedId),
            initialValue:
                ids.contains(widget.selectedId) ? widget.selectedId : null,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: widget.label,
              hintText: 'Select the account used for this payment',
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final account in accounts)
                DropdownMenuItem(
                  value: account.id,
                  child: Text(
                    '${account.bankName} · ${account.holderName?.isNotEmpty == true ? account.holderName : account.accountName} · ${account.accountNumberMasked}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: widget.onSelected,
          );
        },
      );
}
