part of '../pos_billing_controller.dart';

class PosStockLinkIssue {
  final int rowIndex;
  final String message;
  final PosStockLinkIssueType type;

  const PosStockLinkIssue({
    required this.rowIndex,
    required this.message,
    this.type = PosStockLinkIssueType.availableButUnlinked,
  });
}

enum PosStockLinkIssueType {
  availableButUnlinked,
  missingStock,
}
