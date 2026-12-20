part of 'calculate_pos_totals.dart';

extension _CalculatePosTotalsPaymentAllocation on CalculatePosTotals {
  PosMetalTaxBreakdown _metalTaxBreakdown({
    required PosTotalsInput input,
    required double grossAmount,
    required double discountAmount,
    required double metalAmount,
    required double makingCharge,
    required double retailAmount,
    required MetalType metal,
    double? scopedDiscount,
  }) {
    if (input.billType != BillType.gst) {
      return PosMetalTaxBreakdown.zero;
    }

    final sectionGross = input.billingMode == BillingMode.wholesale
        ? metalAmount + makingCharge
        : retailAmount;
    if (sectionGross <= 0) return PosMetalTaxBreakdown.zero;
    final sectionDiscount = scopedDiscount ??
        (grossAmount <= 0 ? 0 : discountAmount * sectionGross / grossAmount);
    final jewelleryTaxable =
        (sectionGross - sectionDiscount).clamp(0.0, sectionGross).toDouble();
    final jewelleryRate =
        input.metalGstRates[metal] ?? input.defaultJewelleryGstRate;
    return PosMetalTaxBreakdown(
      metalTaxable: jewelleryTaxable,
      labourTaxable: 0,
      metalTax: _taxAmount(input, jewelleryTaxable, jewelleryRate),
      labourTax: 0,
    );
  }

  double _taxAmount(PosTotalsInput input, double taxable, double rate) {
    if (taxable <= 0 || rate <= 0) {
      return 0;
    }
    final amount = input.gstPricingMode == GstPricingMode.inclusive
        ? taxable * rate / (1 + rate)
        : taxable * rate;
    if (!input.roundOffGstAmount) {
      return _roundMoney(amount);
    }
    return _roundMoney(amount);
  }

  _PaymentAllocation _allocatePayments(
    PosTotalsInput input,
    double finalPayableAmount,
  ) {
    var remaining = finalPayableAmount;
    if (remaining <= input.amountTolerance) {
      return const _PaymentAllocation();
    }

    double take(double raw) {
      if (remaining <= input.amountTolerance || raw <= 0) {
        return 0;
      }
      final available = _roundMoney(raw);
      final allocated = available > remaining ? remaining : available;
      remaining = _settledBalance(
        remaining - allocated,
        input.amountTolerance,
      );
      return allocated;
    }

    return _PaymentAllocation(
      cash: take(input.cashInput),
      upi: take(input.upiInput),
      card: take(input.cardInput),
      advance: take(input.advanceInput),
    );
  }

  PaymentMode? _changeCreditSourcePaymentMode(
    PosTotalsInput input,
    _PaymentAllocation allocation,
    double changeReturnAmount,
  ) {
    if (changeReturnAmount <= input.amountTolerance) {
      return null;
    }
    if (input.cashInput - allocation.cash > input.amountTolerance) {
      return PaymentMode.cash;
    }
    if (input.upiInput - allocation.upi > input.amountTolerance) {
      return PaymentMode.upi;
    }
    if (input.cardInput - allocation.card > input.amountTolerance) {
      return PaymentMode.card;
    }
    if (input.advanceInput - allocation.advance > input.amountTolerance) {
      return PaymentMode.advance;
    }
    return PaymentMode.cash;
  }

  double _settledBalance(
    double balance,
    double amountTolerance,
  ) {
    if (balance.abs() <= amountTolerance) {
      return 0.0;
    }
    return balance;
  }

  double _roundMoney(double value) {
    return PosMoneyMath.roundToPaisa(value);
  }

  double _roundWeight(double value) {
    return PosWeightMath.roundToThreeDecimals(value);
  }
}
