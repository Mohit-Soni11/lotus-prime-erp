part of '../new_girvi_screen.dart';

class _DisbursementBankPicker extends StatelessWidget {
  const _DisbursementBankPicker({
    required this.mode,
    required this.label,
    required this.accounts,
    required this.loading,
    required this.error,
    required this.selectedId,
    required this.onSelected,
    required this.onRefresh,
  });

  final GirviPaymentMode mode;
  final String label;
  final List<BankAccount> accounts;
  final bool loading;
  final String? error;
  final int? selectedId;
  final ValueChanged<int?> onSelected;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final accountIds = accounts.map((account) => account.id).toSet();
    final validSelectedId = accountIds.contains(selectedId) ? selectedId : null;
    if (!loading && error == null && accounts.isNotEmpty) {
      return BankAccountSelectionField(
        label: 'Bank account for $label',
        dropdownKey: ValueKey('girvi-bank-account-${mode.name}'),
        selectedId: validSelectedId,
        onSelected: onSelected,
        options: [
          for (final account in accounts)
            BankAccountSelectionOption(
              id: account.id,
              label:
                  '${account.bankName} · ${account.holderName?.trim().isNotEmpty == true ? account.holderName!.trim() : account.accountName} · ${BankAccountModel.maskAccountNumber(account.accountNumber)}',
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bank account for $label',
          style: GoogleFonts.inter(
            color: GirviColors.textDark,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        if (loading)
          const LinearProgressIndicator(color: GirviColors.brandGold)
        else
          Row(
            children: [
              Expanded(
                child: Text(
                  error ?? 'Add an active bank account in Shop Profile.',
                  style: GirviStyles.caption.copyWith(
                    color: GirviColors.warning,
                    fontSize: 12,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh bank accounts',
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
              ),
            ],
          ),
      ],
    );
  }
}
