part of '../pos_checkout_repository.dart';

class _CheckoutInvoiceSeries {
  _CheckoutInvoiceSeries(this._db);
  final AppDatabase _db;

  Future<_ResolvedInvoiceNumber> _resolveInvoiceNumber({
    required String shopInitials,
    required String financialYear,
    required BillType billType,
    String? preferredInvoiceNumber,
  }) async {
    final normalizedCode =
        PosInvoiceSeriesFormatter.normalizeBusinessCode(shopInitials);
    final normalizedYear =
        PosInvoiceSeriesFormatter.normalizeFinancialYearToken(financialYear);
    final documentCode = _invoiceDocumentCode(billType);
    final bills = await _db.select(_db.bills).get();

    if (preferredInvoiceNumber != null &&
        !_billNumberExists(bills, preferredInvoiceNumber)) {
      final parsed = PosInvoiceSeriesFormatter.parse(preferredInvoiceNumber);
      if (parsed != null &&
          !parsed.isLegacy &&
          parsed.businessCode == normalizedCode &&
          parsed.documentCode == documentCode &&
          parsed.financialYearToken == normalizedYear &&
          parsed.sequence > 0) {
        return _ResolvedInvoiceNumber(
          billNumber: preferredInvoiceNumber,
          sequence: parsed.sequence,
        );
      }
    }

    var maxSequence = 0;
    for (final bill in bills) {
      final parsed = PosInvoiceSeriesFormatter.parse(bill.billNo);
      if (_billTypeFromStorage(bill.billType) == billType &&
          parsed != null &&
          !parsed.isLegacy &&
          parsed.businessCode == normalizedCode &&
          parsed.documentCode == documentCode &&
          parsed.financialYearToken == normalizedYear &&
          parsed.sequence > maxSequence) {
        maxSequence = parsed.sequence;
      }
    }

    final nextSequence = maxSequence + 1;
    return _ResolvedInvoiceNumber(
      billNumber: _buildBillNumber(
        shopInitials: normalizedCode,
        documentCode: documentCode,
        financialYear: normalizedYear,
        sequence: nextSequence,
      ),
      sequence: nextSequence,
    );
  }

  bool _billNumberExists(List<Bill> bills, String billNumber) {
    return bills.any((bill) => bill.billNo == billNumber);
  }

  String _buildBillNumber({
    required String shopInitials,
    required String documentCode,
    required String financialYear,
    required int sequence,
  }) {
    return PosInvoiceSeriesFormatter.build(
      businessCode: shopInitials,
      documentCode: documentCode,
      financialYearToken: financialYear,
      sequence: sequence,
    );
  }

  String _invoiceDocumentCode(BillType billType) {
    return billType == BillType.gst
        ? PosInvoiceSeriesFormatter.taxInvoiceCode
        : PosInvoiceSeriesFormatter.salesInvoiceCode;
  }

  BillType _billTypeFromStorage(String value) {
    return value.trim().toUpperCase() == 'GST' ? BillType.gst : BillType.normal;
  }

  String _shopInitialsFromBillNo(String billNumber) {
    return PosInvoiceSeriesFormatter.parse(billNumber)?.businessCode ?? 'SH';
  }

  String _financialYearFromBillNo(String billNumber, DateTime invoiceDate) {
    return PosInvoiceSeriesFormatter.parse(billNumber)?.financialYearToken ??
        PosInvoiceSeriesFormatter.financialYearToken(invoiceDate);
  }
}

class _ResolvedInvoiceNumber {
  final String billNumber;
  final int sequence;

  const _ResolvedInvoiceNumber({
    required this.billNumber,
    required this.sequence,
  });
}
