part of '../purchase_entry_repository.dart';

extension _PurchaseLabels on PurchaseEntryRepository {
  String _buildSku(PurchaseMetalType metal, int batchTimestamp, int lineNo) {
    return 'PUR-${metal.name.toUpperCase()}-$batchTimestamp-$lineNo';
  }

  String _resolvePaymentStatus(
    double balanceDue,
    double totalPaid,
    String? dueMode,
  ) {
    if (totalPaid <= 0) {
      return 'UNPAID';
    }
    if (balanceDue <= 0.005 && (dueMode == null || dueMode.trim().isEmpty)) {
      return 'PAID';
    }
    return 'PARTIAL';
  }

  String _categoryLabel(PurchaseMetalType metal) {
    switch (metal) {
      case PurchaseMetalType.gold:
        return StockCategory.gold.label;
      case PurchaseMetalType.silver:
        return StockCategory.silver.label;
      case PurchaseMetalType.platinum:
        return StockCategory.platinum.label;
      case PurchaseMetalType.diamond:
        return StockCategory.diamond.label;
    }
  }

  String _purityLabel(PurchaseVoucherItemDraft item) {
    if (item.purity <= 0) {
      return '';
    }
    return item.purity == item.purity.roundToDouble()
        ? item.purity.round().toString()
        : item.purity.toStringAsFixed(2);
  }

  String _buildStockDescription({
    required String voucherNo,
    required String partyName,
    required String companyLabel,
    required String segmentLabel,
    required String purityLabel,
    required double labourCharge,
    required MakingChargesType labourType,
  }) {
    final parts = <String>[
      'Purchased via $voucherNo from $partyName',
      if (companyLabel.trim().isNotEmpty) 'Company ${companyLabel.trim()}',
      if (segmentLabel.trim().isNotEmpty) 'Segment ${segmentLabel.trim()}',
      if (purityLabel.isNotEmpty) purityLabel,
      if (labourCharge > 0)
        'Labour ${labourType.label}: ${labourCharge.toStringAsFixed(2)}',
    ];
    return parts.join(' • ');
  }
}
