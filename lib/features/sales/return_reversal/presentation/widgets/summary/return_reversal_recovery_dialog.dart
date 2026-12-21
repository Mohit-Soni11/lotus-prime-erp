part of 'return_reversal_invoice_summary_panel.dart';

typedef _RecoveryConfirmation = ({
  double amount,
  int? account,
  ReturnReversalSettlementMode mode,
  String reason
});

class _RecoveryDialog extends StatefulWidget {
  const _RecoveryDialog(this.document);
  final ReturnReversalSourceDocument document;
  @override
  State<_RecoveryDialog> createState() => _RecoveryDialogState();
}

class _RecoveryDialogState extends State<_RecoveryDialog> {
  String reason = '';
  String received = '';
  int? bank;
  bool confirmed = false;
  ReturnReversalSettlementMode mode = ReturnReversalSettlementMode.cashRecovery;
  @override
  Widget build(BuildContext context) {
    final doc = widget.document;
    final paid = RupeePrecision.round(doc.paidAmount);
    final needsBank = mode != ReturnReversalSettlementMode.cashRecovery;
    final valid = confirmed &&
        reason.trim().isNotEmpty &&
        (!needsBank || bank != null) &&
        (paid == 0 || double.tryParse(received.trim()) == paid);
    return AlertDialog(
        title: const Text('Exceptional old metal return'),
        scrollable: true,
        content: SizedBox(
            width: 440,
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${doc.documentNo}  |  ${doc.customerName}'),
                  const SizedBox(height: 12),
                  Text('Full recovery required   Rs ${paid.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  if (doc.dueAmount > 0)
                    Text(
                        'Unpaid balance to cancel   Rs ${doc.dueAmount.toStringAsFixed(2)}'),
                  if (paid > 0) ...[
                    DropdownButton<ReturnReversalSettlementMode>(
                        isExpanded: true,
                        value: mode,
                        items: const [
                          DropdownMenuItem(
                              value: ReturnReversalSettlementMode.cashRecovery,
                              child: Text('Cash received')),
                          DropdownMenuItem(
                              value: ReturnReversalSettlementMode.upiRecovery,
                              child: Text('UPI received')),
                          DropdownMenuItem(
                              value: ReturnReversalSettlementMode.bankRecovery,
                              child: Text('Bank transfer received')),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            mode = v;
                            bank = null;
                            confirmed = false;
                          });
                        }),
                    if (needsBank)
                      ActiveBankAccountPicker(
                          selectedId: bank,
                          onSelected: (id) => setState(() {
                                bank = id;
                                confirmed = false;
                              })),
                    TextField(
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Amount actually recovered'),
                        onChanged: (v) => setState(() {
                              received = v;
                              confirmed = false;
                            })),
                  ],
                  TextField(
                      decoration: const InputDecoration(
                          labelText: 'Reason for exception'),
                      onChanged: (v) => setState(() => reason = v)),
                  CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: confirmed,
                      onChanged: (v) => setState(() => confirmed = v ?? false),
                      title: Text(paid > 0
                          ? 'I verified all items and received the full amount.'
                          : 'I verified all items and no payout was made.')),
                ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: valid
                  ? () => Navigator.pop(context, (
                        amount: paid,
                        account: bank,
                        mode: mode,
                        reason: reason.trim()
                      ))
                  : null,
              child: const Text('Confirm return')),
        ]);
  }
}
