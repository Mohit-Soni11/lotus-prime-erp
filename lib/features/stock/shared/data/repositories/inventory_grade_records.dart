part of 'inventory_grade_repository.dart';

class InventoryGradeSummary {
  final String gradeLabel;
  final int totalUnits;
  final int availableUnits;
  final int soldUnits;
  final int totalPieces;
  final int availablePieces;
  final int soldPieces;
  final int totalSets;
  final int availableSets;
  final String quantityUnitLabel;
  final double totalDisplayUnits;
  final double availableDisplayUnits;
  final double soldDisplayUnits;
  final int companyCount;
  final int purityGroupCount;
  final double grossWeight;
  final double netWeight;
  final double soldWeight;
  final double actualFine;
  final double valuationFine;
  final double stockValue;
  final List<InventoryGradeAvailableInfo> availableInfo;

  const InventoryGradeSummary({
    required this.gradeLabel,
    required this.totalUnits,
    required this.availableUnits,
    required this.soldUnits,
    required this.totalPieces,
    required this.availablePieces,
    required this.soldPieces,
    required this.totalSets,
    required this.availableSets,
    required this.quantityUnitLabel,
    required this.totalDisplayUnits,
    required this.availableDisplayUnits,
    required this.soldDisplayUnits,
    required this.companyCount,
    required this.purityGroupCount,
    required this.grossWeight,
    required this.netWeight,
    required this.soldWeight,
    required this.actualFine,
    required this.valuationFine,
    required this.stockValue,
    required this.availableInfo,
  });
}

class InventoryGradeAvailableInfo {
  final String itemType;
  final String segment;
  final String itemName;
  final int pieces;
  final double grossWeight;
  final double netWeight;

  const InventoryGradeAvailableInfo({
    required this.itemType,
    required this.segment,
    required this.itemName,
    required this.pieces,
    required this.grossWeight,
    required this.netWeight,
  });
}

class InventoryGradeUnit {
  final int unitId;
  final int stockItemId;
  final String unitCode;
  final String batchCode;
  final String itemType;
  final String quantityMode;
  final int packetCount;
  final int piecesPerPacket;
  final String companyName;
  final String segment;
  final String itemName;
  final String huid;
  final String huidList;
  final double grossWeight;
  final double lessWeight;
  final double netWeight;
  final double purityPercent;
  final double actualFine;
  final double wastagePercentSource;
  final double wastageFine;
  final double valuationFine;
  final double ratePerGram;
  final double makingAmount;
  final double unitCost;
  final int totalPieces;
  final int availablePieces;
  final int soldPieces;
  final double totalGrossWeight;
  final double totalNetWeight;
  final double availableGrossWeight;
  final double availableNetWeight;
  final double soldNetWeight;
  final double reconciledNetWeight;
  final int soldQuantity;
  final String supplierName;
  final String supplierMobile;
  final String supplierGstNumber;
  final String taxType;
  final String supplierInvoiceNo;
  final double grandTotal;
  final double gstAmount;
  final String voucherMeta;
  final int batchCreatedAt;
  final String status;
  final String sourceItemNames;

  const InventoryGradeUnit({
    required this.unitId,
    required this.stockItemId,
    required this.unitCode,
    required this.batchCode,
    required this.itemType,
    required this.quantityMode,
    required this.packetCount,
    required this.piecesPerPacket,
    required this.companyName,
    required this.segment,
    required this.itemName,
    required this.huid,
    required this.huidList,
    required this.grossWeight,
    required this.lessWeight,
    required this.netWeight,
    required this.purityPercent,
    required this.actualFine,
    required this.wastagePercentSource,
    required this.wastageFine,
    required this.valuationFine,
    required this.ratePerGram,
    required this.makingAmount,
    required this.unitCost,
    required this.totalPieces,
    required this.availablePieces,
    required this.soldPieces,
    required this.totalGrossWeight,
    required this.totalNetWeight,
    required this.availableGrossWeight,
    required this.availableNetWeight,
    required this.soldNetWeight,
    required this.reconciledNetWeight,
    required this.soldQuantity,
    required this.supplierName,
    required this.supplierMobile,
    required this.supplierGstNumber,
    required this.taxType,
    required this.supplierInvoiceNo,
    required this.grandTotal,
    required this.gstAmount,
    required this.voucherMeta,
    required this.batchCreatedAt,
    required this.status,
    required this.sourceItemNames,
  });

  factory InventoryGradeUnit.fromRow(QueryRow row) {
    String text(String column) {
      final value = row.data[column];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      return '';
    }

    double number(String column) {
      final value = row.data[column];
      if (value is num) return value.toDouble();
      return 0.0;
    }

    int integer(String column) {
      final value = row.data[column];
      if (value is num) return value.toInt();
      return 0;
    }

    return InventoryGradeUnit(
      unitId: integer('unit_id'),
      stockItemId: integer('stock_item_id'),
      unitCode: text('unit_code'),
      batchCode: text('batch_code'),
      itemType: text('item_type'),
      quantityMode: text('quantity_mode'),
      packetCount: integer('packet_count'),
      piecesPerPacket: integer('pieces_per_packet'),
      companyName: text('company_name'),
      segment: text('segment'),
      itemName: text('item_name'),
      huid: text('huid'),
      huidList: text('huid_list'),
      grossWeight: number('gross_weight'),
      lessWeight: number('less_weight'),
      netWeight: number('net_weight'),
      purityPercent: number('purity_percent'),
      actualFine: number('actual_fine'),
      wastagePercentSource: number('wastage_percent'),
      wastageFine: number('wastage_fine'),
      valuationFine: number('valuation_fine'),
      ratePerGram: number('rate_per_gram'),
      makingAmount: number('making_amount'),
      unitCost: number('unit_cost'),
      totalPieces: integer('total_pieces'),
      availablePieces: integer('available_pieces'),
      soldPieces: integer('sold_pieces'),
      totalGrossWeight: number('total_gross_weight'),
      totalNetWeight: number('total_net_weight'),
      availableGrossWeight: number('available_gross_weight'),
      availableNetWeight: number('available_net_weight'),
      soldNetWeight: number('sold_net_weight'),
      reconciledNetWeight: number('reconciled_net_weight'),
      soldQuantity: integer('sold_quantity'),
      supplierName: text('supplier_name'),
      supplierMobile: text('supplier_mobile'),
      supplierGstNumber: text('supplier_gst_number'),
      taxType: text('tax_type'),
      supplierInvoiceNo: text('supplier_invoice_no'),
      grandTotal: number('grand_total'),
      gstAmount: number('gst_amount'),
      voucherMeta: text('payment_meta'),
      batchCreatedAt: integer('batch_created_at'),
      status: text('status'),
      sourceItemNames: text('source_item_names'),
    );
  }
}

String inventoryAggregateUnitLabel(Set<String> unitLabels) {
  final labels = unitLabels
      .map((label) => label.trim().toLowerCase())
      .where((label) => label.isNotEmpty)
      .toSet();
  if (labels.length == 1) return labels.single;
  return 'mixed';
}

String inventoryTitleCase(String value) {
  return value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .map((part) {
    final lower = part.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }).join(' ');
}
