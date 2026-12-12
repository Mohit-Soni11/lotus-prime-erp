part of 'due_collection_entry_screen.dart';

class _BankAccountDropdown extends StatelessWidget {
  const _BankAccountDropdown({required this.ctrl});

  final DueCollectionEntryController ctrl;

  @override
  Widget build(BuildContext context) {
    final accounts = ctrl.bankAccounts;
    if (accounts.isEmpty) {
      return const _MessageBox(
        message:
            'No active bank account found. Add one in Shop Profile → Banking.',
        isError: true,
      );
    }
    return BankAccountSelectionField(
      label: 'Receiving bank account',
      selectedId: ctrl.selectedBankAccount?.id,
      onSelected: ctrl.setBankAccount,
      options: [
        for (final account in accounts)
          BankAccountSelectionOption(
            id: account.id,
            label: account.selectionLabel,
          ),
      ],
    );
  }
}
