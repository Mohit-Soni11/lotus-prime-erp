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

    if (preferredInvoiceNumber != null &&
        !await _billNumberExists(preferredInvoiceNumber)) {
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

    final last = await _db.customSelect(
      InvoiceSeriesSql.latest,
      variables: [
        Variable.withString('$normalizedCode-$documentCode-$normalizedYear-'),
        Variable.withInt(billType == BillType.gst ? 1 : 0),
      ],
      readsFrom: {_db.bills},
    ).getSingleOrNull();
    var sequence = last?.read<int>('sequence') ?? 0;
    // Historical imports can have inconsistent bill types. Never reuse a
    // number already occupied in another series, even for those imports.
    while (true) {
      if (sequence == 0x7fffffffffffffff) {
        throw StateError('Invoice sequence exhausted.');
      }
      sequence++;
      final number = PosInvoiceSeriesFormatter.build(
        businessCode: normalizedCode,
        documentCode: documentCode,
        financialYearToken: normalizedYear,
        sequence: sequence,
      );
      if (!await _billNumberExists(number)) {
        return _ResolvedInvoiceNumber(billNumber: number, sequence: sequence);
      }
    }
  }

  Future<bool> _billNumberExists(String number) async {
    final row = await _db.customSelect(
      'SELECT 1 FROM bills WHERE bill_no = ? LIMIT 1',
      variables: [Variable.withString(number)],
      readsFrom: {_db.bills},
    ).getSingleOrNull();
    return row != null;
  }

  String _invoiceDocumentCode(BillType billType) {
    return billType == BillType.gst
        ? PosInvoiceSeriesFormatter.taxInvoiceCode
        : PosInvoiceSeriesFormatter.salesInvoiceCode;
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
