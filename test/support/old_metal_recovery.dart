import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/sales/return_reversal/data/repositories/return_reversal_drift_repository.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_operation_type.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_process.dart';

Future<void> recoverMetal(AppDatabase db, String voucher,
    {double? amount, int? bank}) async {
  final repo = ReturnReversalDriftRepository(db);
  final doc = (await repo.findSourceDocumentByNumber(voucher))!;
  await repo.processReturn(ReturnReversalProcessRequest(
      operationType: ReturnReversalOperationType.salesReturn,
      sourceDocument: doc,
      confirmedRecovery: amount ?? doc.paidAmount,
      recoveryAccountId: bank,
      settlementMode: bank == null
          ? ReturnReversalSettlementMode.cashRecovery
          : ReturnReversalSettlementMode.upiRecovery,
      operatorNote: 'Full recovery verified',
      lines: [
        for (final l in doc.lineItems)
          ReturnReversalProcessLineInput(
              sourceLineNo: l.lineNo,
              receivedNetWeight: l.netWeight,
              huidMatched: true,
              unitMatched: true,
              includeMakingCharge: false,
              stockDisposition: ReturnReversalStockDisposition.notApplicable)
      ]));
}
