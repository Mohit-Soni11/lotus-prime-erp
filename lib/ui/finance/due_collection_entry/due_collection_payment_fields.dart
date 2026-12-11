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
            label: _bankAccountLabel(account),
          ),
      ],
    );
  }
}

String _bankAccountLabel(DueCollectionBankAccountModel account) {
  final bankName = account.bankName.trim();
  final accountName = account.accountName.trim();
  final number = account.accountNumber.trim();
  final maskedNumber = number.startsWith('UPI:')
      ? number.substring(4)
      : number.length <= 4
          ? number
          : 'xxxx xxxx ${number.substring(number.length - 4)}';
  return [
    if (bankName.isNotEmpty) bankName,
    if (accountName.isNotEmpty) accountName,
    if (maskedNumber.isNotEmpty) maskedNumber,
  ].join(' · ');
}
