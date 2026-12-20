part of 'sales_report_excel_builder.dart';

class _GstBreakup {
  final double cgst;
  final double sgst;
  final double igst;

  const _GstBreakup({
    required this.cgst,
    required this.sgst,
    required this.igst,
  });
}

class _HsnGstAccumulator {
  final String hsnCode;
  final double gstRate;
  final Set<int> invoiceIds = <int>{};
  int lineItemCount = 0;
  int pieces = 0;
  double taxableAmount = 0;
  double cgstAmount = 0;
  double sgstAmount = 0;
  double igstAmount = 0;
  double gstAmount = 0;
  double invoiceAmount = 0;

  _HsnGstAccumulator({
    required this.hsnCode,
    required this.gstRate,
  });

  _HsnGstRow toRow() {
    return _HsnGstRow(
      hsnCode: hsnCode,
      gstRate: gstRate,
      invoiceCount: invoiceIds.length,
      lineItemCount: lineItemCount,
      pieces: pieces,
      taxableAmount: taxableAmount,
      cgstAmount: cgstAmount,
      sgstAmount: sgstAmount,
      igstAmount: igstAmount,
      gstAmount: gstAmount,
      invoiceAmount: invoiceAmount,
    );
  }
}

class _HsnGstRow {
  final String hsnCode;
  final double gstRate;
  final int invoiceCount;
  final int lineItemCount;
  final int pieces;
  final double taxableAmount;
  final double cgstAmount;
  final double sgstAmount;
  final double igstAmount;
  final double gstAmount;
  final double invoiceAmount;

  const _HsnGstRow({
    required this.hsnCode,
    required this.gstRate,
    required this.invoiceCount,
    required this.lineItemCount,
    required this.pieces,
    required this.taxableAmount,
    required this.cgstAmount,
    required this.sgstAmount,
    required this.igstAmount,
    required this.gstAmount,
    required this.invoiceAmount,
  });
}

class _CustomerSalesAccumulator {
  final String customerName;
  final String mobile;
  final Set<int> invoiceIds = <int>{};
  final Set<String> businessTypes = <String>{};
  final Set<String> gstins = <String>{};
  double grossAmount = 0;
  double discountAmount = 0;
  double taxableAmount = 0;
  double gstAmount = 0;
  double finalAmount = 0;
  double paidAmount = 0;
  double dueAmount = 0;
  double advanceAmount = 0;
  double tradeInDeduction = 0;

  _CustomerSalesAccumulator({
    required this.customerName,
    required this.mobile,
  });

  _CustomerSalesRow toRow() {
    final normalizedBusinessTypes = businessTypes
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet();
    final normalizedGstins = gstins
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet();
    return _CustomerSalesRow(
      customerName: customerName,
      mobile: mobile,
      gstin: normalizedGstins.isEmpty
          ? ''
          : normalizedGstins.length == 1
              ? normalizedGstins.first
              : 'MULTIPLE',
      businessType: normalizedBusinessTypes.length == 1
          ? normalizedBusinessTypes.first
          : 'MIXED',
      invoiceCount: invoiceIds.length,
      grossAmount: grossAmount,
      discountAmount: discountAmount,
      taxableAmount: taxableAmount,
      gstAmount: gstAmount,
      finalAmount: finalAmount,
      paidAmount: paidAmount,
      dueAmount: dueAmount,
      advanceAmount: advanceAmount,
      tradeInDeduction: tradeInDeduction,
    );
  }
}

class _CustomerSalesRow {
  final String customerName;
  final String mobile;
  final String gstin;
  final String businessType;
  final int invoiceCount;
  final double grossAmount;
  final double discountAmount;
  final double taxableAmount;
  final double gstAmount;
  final double finalAmount;
  final double paidAmount;
  final double dueAmount;
  final double advanceAmount;
  final double tradeInDeduction;

  const _CustomerSalesRow({
    required this.customerName,
    required this.mobile,
    required this.gstin,
    required this.businessType,
    required this.invoiceCount,
    required this.grossAmount,
    required this.discountAmount,
    required this.taxableAmount,
    required this.gstAmount,
    required this.finalAmount,
    required this.paidAmount,
    required this.dueAmount,
    required this.advanceAmount,
    required this.tradeInDeduction,
  });
}

class _MetalGradeAccumulator {
  final String metalType;
  final String purity;
  final Set<int> invoiceIds = <int>{};
  int lineItemCount = 0;
  int pieces = 0;
  double grossWeight = 0;
  double netWeight = 0;
  double itemAmount = 0;
  double makingAmount = 0;

  _MetalGradeAccumulator({
    required this.metalType,
    required this.purity,
  });

  _MetalGradeRow toRow() {
    return _MetalGradeRow(
      metalType: metalType,
      purity: purity,
      invoiceCount: invoiceIds.length,
      lineItemCount: lineItemCount,
      pieces: pieces,
      grossWeight: grossWeight,
      netWeight: netWeight,
      itemAmount: itemAmount,
      makingAmount: makingAmount,
    );
  }
}

class _MetalGradeRow {
  final String metalType;
  final String purity;
  final int invoiceCount;
  final int lineItemCount;
  final int pieces;
  final double grossWeight;
  final double netWeight;
  final double itemAmount;
  final double makingAmount;

  const _MetalGradeRow({
    required this.metalType,
    required this.purity,
    required this.invoiceCount,
    required this.lineItemCount,
    required this.pieces,
    required this.grossWeight,
    required this.netWeight,
    required this.itemAmount,
    required this.makingAmount,
  });
}
