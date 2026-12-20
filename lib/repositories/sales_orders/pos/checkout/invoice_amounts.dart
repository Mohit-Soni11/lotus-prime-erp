part of '../pos_checkout_repository.dart';

double _parseSafeNumber(String text) {
  return PosNumberParser.parseNonNegative(text);
}

_PosInvoiceMoneySnapshot _moneySnapshot(PosInvoiceModel invoice,
    {double laterReceipts = 0}) {
  final totalGst = _roundMoney(invoice.totalGst);
  final interState = _isInterStateSupply(invoice);
  final cgst = interState ? 0.0 : _roundMoney(totalGst / 2);
  final sgst = interState ? 0.0 : _roundMoney(totalGst - cgst);
  final igst = interState ? totalGst : 0.0;
  final cashPaid = _roundMoney(invoice.cashPaid);
  final upiPaid = _roundMoney(invoice.upiPaid);
  final cardPaid = _roundMoney(invoice.cardPaid);
  final advancePaid = _roundMoney(invoice.advancePaid);
  final totalPaid =
      Money.sum([cashPaid, upiPaid, cardPaid, advancePaid, laterReceipts]);
  final netPayable = _roundMoney(invoice.netPayable);
  final balanceAmount = _settleMoney(netPayable - totalPaid);
  final dueAmount = balanceAmount > 0.005 ? balanceAmount : 0.0;

  return _PosInvoiceMoneySnapshot(
    grossAmount: _roundMoney(invoice.grossAmount),
    discountAmount: _roundMoney(invoice.discountAmount),
    taxableAmount: _roundMoney(invoice.taxableAmount),
    cgst: cgst,
    sgst: sgst,
    igst: igst,
    totalGst: totalGst,
    totalMakingCharge: _roundMoney(invoice.totalMakingCharge),
    roundOffAmount: _roundMoney(invoice.roundOffAmount),
    netPayable: netPayable,
    cashPaid: cashPaid,
    upiPaid: upiPaid,
    cardPaid: cardPaid,
    advancePaid: advancePaid,
    totalPaid: totalPaid,
    balanceAmount: balanceAmount,
    dueAmount: dueAmount,
    tradeInDeduction: _roundMoney(invoice.totalTradeInDeduction),
  );
}

_PosLineTaxSnapshot _lineTaxSnapshot(
  SaleItemModel item,
  PosInvoiceModel invoice,
  _PosInvoiceMoneySnapshot money,
) {
  final metalAllocation = invoice.billingMode == BillingMode.wholesale
      ? null
      : invoice.metalPaymentAllocations
          .where((allocation) => allocation.metal == item.metal)
          .firstOrNull;
  final metalGross = invoice.saleItems
      .where((line) => line.metal == item.metal)
      .fold(0.0, (sum, line) => sum + line.totalValue);
  final metalRatio = _allocationRatio(
    scopedGross: item.totalValue,
    invoiceGross: metalGross,
  );
  final ratio = _allocationRatio(
    scopedGross: item.totalValue,
    invoiceGross: money.grossAmount,
  );
  final scopedTaxable = metalAllocation == null
      ? money.taxableAmount * ratio
      : invoice.gstPricingMode == GstPricingMode.inclusive
          ? metalGross -
              metalAllocation.discountAmount -
              metalAllocation.gstAmount
          : metalGross - metalAllocation.discountAmount;
  final taxable = _roundMoney(
      metalAllocation == null ? scopedTaxable : scopedTaxable * metalRatio);
  final scopedGst = metalAllocation?.gstAmount ?? money.totalGst * ratio;
  final lineGst =
      _roundMoney(metalAllocation == null ? scopedGst : scopedGst * metalRatio);
  final cgst = _isInterStateSupply(invoice) ? 0.0 : _roundMoney(lineGst / 2);
  final sgst = _isInterStateSupply(invoice) ? 0.0 : _roundMoney(lineGst - cgst);
  final igst = _isInterStateSupply(invoice) ? lineGst : 0.0;
  final totalGst = _roundMoney(cgst + sgst + igst);
  final gstRate = taxable.abs() <= 0.005 ? 0.0 : (totalGst / taxable) * 100;

  return _PosLineTaxSnapshot(
    taxableAmount: taxable,
    gstRate: _roundMoney(gstRate),
    cgst: cgst,
    sgst: sgst,
    igst: igst,
    totalGst: totalGst,
    invoiceValue: _roundMoney(taxable + totalGst),
  );
}

double _allocationRatio({
  required double scopedGross,
  required double invoiceGross,
}) {
  if (scopedGross <= 0.005) return 0;
  if (invoiceGross.abs() <= 0.005) return 1;
  return scopedGross / invoiceGross;
}

bool _isInterStateSupply(PosInvoiceModel invoice) {
  final jurisdiction = GstJurisdictionResolver.resolve(
    shopGstin: invoice.shopGstin,
    shopStateCode: invoice.shopStateCode,
    shopStateName: invoice.shopAddress,
    customerGstin: invoice.customerGstin,
    customerStateCode: invoice.customerStateCode,
    customerStateName: invoice.customerCity,
    placeOfSupply: invoice.placeOfSupply,
  );
  return jurisdiction.isResolved && jurisdiction.isInterState;
}

String _resolvePaymentStatus(_PosInvoiceMoneySnapshot money) {
  if (money.netPayable < 0 || money.balanceAmount < -0.50) {
    return 'CREDIT';
  }
  if (money.totalPaid <= 0.005) {
    return 'UNPAID';
  }
  if (money.dueAmount > 0.005) {
    return 'PARTIAL';
  }
  return 'PAID';
}

double _roundMoney(double amount) {
  return PosMoneyMath.roundToPaisa(amount);
}

double _settleMoney(double amount) {
  return PosMoneyMath.settlePaisa(amount);
}

class _PosInvoiceMoneySnapshot {
  const _PosInvoiceMoneySnapshot({
    required this.grossAmount,
    required this.discountAmount,
    required this.taxableAmount,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.totalGst,
    required this.totalMakingCharge,
    required this.roundOffAmount,
    required this.netPayable,
    required this.cashPaid,
    required this.upiPaid,
    required this.cardPaid,
    required this.advancePaid,
    required this.totalPaid,
    required this.balanceAmount,
    required this.dueAmount,
    required this.tradeInDeduction,
  });

  final double grossAmount;
  final double discountAmount;
  final double taxableAmount;
  final double cgst;
  final double sgst;
  final double igst;
  final double totalGst;
  final double totalMakingCharge;
  final double roundOffAmount;
  final double netPayable;
  final double cashPaid;
  final double upiPaid;
  final double cardPaid;
  final double advancePaid;
  final double totalPaid;
  final double balanceAmount;
  final double dueAmount;
  final double tradeInDeduction;
}

class _PosLineTaxSnapshot {
  const _PosLineTaxSnapshot({
    required this.taxableAmount,
    required this.gstRate,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.totalGst,
    required this.invoiceValue,
  });

  final double taxableAmount;
  final double gstRate;
  final double cgst;
  final double sgst;
  final double igst;
  final double totalGst;
  final double invoiceValue;
}
