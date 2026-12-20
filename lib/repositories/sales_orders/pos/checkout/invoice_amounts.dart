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

// Allocate integer paise once per bill. Every component must balance to the
// header, including when a group has several identical fractional lines.
List<double> _splitAmount(double total, List<double> weights) {
  if (weights.isEmpty) return const [];
  final basis = weights.fold(0.0, (a, b) => a + b);
  final target = (total * 100).round();
  var allocated = 0;
  var running = 0.0;
  return List.generate(weights.length, (i) {
    running += weights[i];
    final next = i == weights.length - 1
        ? target
        : (target * (basis == 0 ? (i + 1) / weights.length : running / basis))
            .round();
    final amount = (next - allocated) / 100;
    allocated = next;
    return amount;
  });
}

List<_PosLineTaxSnapshot> _invoiceLines(
    PosInvoiceModel invoice, _PosInvoiceMoneySnapshot money) {
  final items = invoice.saleItems;
  if (items.isEmpty) return const [];
  final wholesale = invoice.billingMode == BillingMode.wholesale;
  final gross = List<double>.filled(items.length, 0);
  final taxBasis = List<double>.filled(items.length, 0);
  final taxableBasis = List<double>.filled(items.length, 0);
  for (final metal in items.map((i) => i.metal).toSet()) {
    final indexes = [
      for (var i = 0; i < items.length; i++)
        if (items[i].metal == metal) i
    ];
    final lines = indexes.map((i) => items[i]).toList();
    final allocation = invoice.metalPaymentAllocations
        .where((a) => a.metal == metal)
        .firstOrNull;
    final retailGross = lines.fold(0.0, (s, i) => s + i.totalValue);
    final groupGross = wholesale
        ? (items.every((i) => i.metal == metal)
            ? money.grossAmount
            : allocation?.grossAmount)
        : retailGross;
    if (groupGross == null) {
      throw StateError('Refresh wholesale metal totals before billing.');
    }
    final making = lines.fold(0.0, (s, i) => s + i.wholesaleLabourAmt);
    final metalValues = wholesale
        ? _splitAmount(groupGross - making, lines.map((i) => i.fineWt).toList())
        : const <double>[];
    final weights = [
      for (var j = 0; j < lines.length; j++)
        wholesale
            ? _roundMoney(metalValues[j] + lines[j].wholesaleLabourAmt)
            : lines[j].totalValue
    ];
    final groupTax = allocation?.gstAmount ??
        (money.grossAmount == 0
            ? 0.0
            : money.totalGst * groupGross / money.grossAmount);
    final discount = allocation?.discountAmount ??
        (money.grossAmount == 0
            ? 0.0
            : money.discountAmount * groupGross / money.grossAmount);
    final groupTaxable = groupGross -
        discount -
        (invoice.gstPricingMode == GstPricingMode.inclusive ? groupTax : 0.0);
    for (var j = 0; j < indexes.length; j++) {
      final i = indexes[j];
      final ratio = groupGross == 0 ? 0.0 : weights[j] / groupGross;
      gross[i] = weights[j];
      taxBasis[i] = groupTax * ratio;
      taxableBasis[i] = groupTaxable * ratio;
    }
  }
  final taxable = _splitAmount(money.taxableAmount, taxableBasis);
  final taxes = _splitAmount(money.totalGst, taxBasis);
  final central = _splitAmount(money.cgst, taxes);
  return List.generate(items.length, (i) {
    final tax = taxes[i];
    final igst = money.igst == 0 ? 0.0 : tax;
    return _PosLineTaxSnapshot(
        gross: gross[i],
        taxableAmount: taxable[i],
        gstRate:
            taxable[i].abs() <= 0.005 ? 0 : _roundMoney(tax / taxable[i] * 100),
        cgst: central[i],
        sgst: _roundMoney(tax - igst - central[i]),
        igst: igst,
        totalGst: tax,
        invoiceValue: _roundMoney(taxable[i] + tax));
  });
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
  final double gross;
  const _PosLineTaxSnapshot({
    required this.gross,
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
