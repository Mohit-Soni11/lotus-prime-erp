import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../services/pos_payment_labels.dart';

class PosInvoiceReadinessInput {
  const PosInvoiceReadinessInput({
    required this.saleItems,
    required this.tradeInItems,
    required this.billingMode,
    required this.finalPayableAmount,
    required this.hasChangeReturn,
    required this.hasConfirmedChangeReturn,
    required this.changeReturnMethod,
    required this.balanceDue,
    required this.hasSelectedCustomer,
    required this.hasPromiseDate,
    required this.cashInput,
    required this.upiInput,
    required this.cardInput,
    required this.advanceInput,
    this.amountTolerance = 0.005,
    this.weightTolerance = 0.0001,
  });

  final List<SaleItemModel> saleItems;
  final List<TradeInItemModel> tradeInItems;
  final BillingMode billingMode;
  final double finalPayableAmount;
  final bool hasChangeReturn;
  final bool hasConfirmedChangeReturn;
  final RefundMethod? changeReturnMethod;
  final double balanceDue;
  final bool hasSelectedCustomer;
  final bool hasPromiseDate;
  final double cashInput;
  final double upiInput;
  final double cardInput;
  final double advanceInput;
  final double amountTolerance;
  final double weightTolerance;
}

class PosInvoiceReadinessValidator {
  const PosInvoiceReadinessValidator();

  String? validate(PosInvoiceReadinessInput input) {
    if (input.saleItems.isEmpty && input.tradeInItems.isEmpty) {
      return 'The cart is empty. Please add at least one item before generating an invoice.';
    }

    final paymentError = _validatePaymentInputs(input);
    if (paymentError != null) {
      return paymentError;
    }

    final duplicateItemError = _validateUniqueSaleItemReferences(
      input.saleItems,
    );
    if (duplicateItemError != null) {
      return duplicateItemError;
    }

    for (int index = 0; index < input.saleItems.length; index++) {
      final item = input.saleItems[index];
      final rowNumber = index + 1;
      if (item.netWt <= input.weightTolerance) {
        return 'Enter gross weight for item row $rowNumber before generating an invoice.';
      }
      if (input.billingMode == BillingMode.wholesale && item.fineWt <= 0) {
        return 'Enter valid purity or tunch for wholesale row $rowNumber.';
      }
      if (input.billingMode == BillingMode.retail && item.rate <= 0) {
        return 'Enter a valid rate for item row $rowNumber before generating an invoice.';
      }
      if (input.billingMode == BillingMode.retail &&
          item.totalValue <= input.amountTolerance) {
        return 'Complete item row $rowNumber before generating an invoice.';
      }
    }

    for (int index = 0; index < input.tradeInItems.length; index++) {
      final item = input.tradeInItems[index];
      final rowNumber = index + 1;
      if (item.netWt <= input.weightTolerance) {
        return 'Enter gross weight for exchange row $rowNumber before generating an invoice.';
      }
      if (input.billingMode == BillingMode.wholesale && item.usesNetRate) {
        return 'Enter tunch for silver inward row $rowNumber to calculate fine weight.';
      }
      if (item.invalidPurity) {
        return 'Enter valid purity for exchange row $rowNumber (0 to 100% or a silver grade).';
      }
      if (item.rate <= 0) {
        return 'Enter a valid rate for exchange row $rowNumber before generating an invoice.';
      }
      if (item.totalValue <= input.amountTolerance) {
        return 'Complete exchange row $rowNumber before generating an invoice.';
      }
    }

    if (!_hasBillableItem(input)) {
      return 'Complete at least one billable item before generating an invoice.';
    }

    if (input.finalPayableAmount < -input.amountTolerance) {
      return 'This bill creates a refund or exchange balance. Please use the separate refund or exchange flow.';
    }

    if (input.hasChangeReturn) {
      if (input.changeReturnMethod == null) {
        return 'Settle the excess amount before generating the invoice.';
      }
      if (!input.hasConfirmedChangeReturn) {
        return 'Select or create a customer before recording a refund payable.';
      }
    }

    if (input.balanceDue > input.amountTolerance) {
      if (!input.hasSelectedCustomer) {
        return 'Select or create a customer before saving a due bill.';
      }
      if (!input.hasPromiseDate) {
        return 'Select a promise date before saving a due bill.';
      }
    }

    if (input.advanceInput > input.amountTolerance &&
        !input.hasSelectedCustomer) {
      return 'Select or create a customer before using advance payment.';
    }

    return null;
  }

  String? _validatePaymentInputs(PosInvoiceReadinessInput input) {
    final payments = <String, double>{
      'Cash received': input.cashInput,
      PosPaymentLabels.upi: input.upiInput,
      'Card payment': input.cardInput,
      'Customer advance': input.advanceInput,
    };

    for (final entry in payments.entries) {
      if (entry.value < -input.amountTolerance) {
        return '${entry.key} cannot be negative.';
      }
    }
    return null;
  }

  bool _hasBillableItem(PosInvoiceReadinessInput input) {
    return input.saleItems.any(
          (item) =>
              item.netWt > input.weightTolerance &&
              (input.billingMode == BillingMode.wholesale || item.rate > 0) &&
              (input.billingMode == BillingMode.wholesale ||
                  item.totalValue > input.amountTolerance),
        ) ||
        input.tradeInItems.any(
          (item) =>
              item.netWt > input.weightTolerance &&
              item.rate > 0 &&
              item.totalValue > input.amountTolerance,
        );
  }

  String? _validateUniqueSaleItemReferences(List<SaleItemModel> saleItems) {
    final huidRows = <String, int>{};

    for (int index = 0; index < saleItems.length; index++) {
      final rowNumber = index + 1;
      for (final value in saleItems[index].huidValues) {
        final huid = value.trim().toUpperCase();
        if (huid.isEmpty) {
          continue;
        }
        final firstRow = huidRows[huid];
        if (firstRow != null) {
          return 'HUID $huid is already used in item row $firstRow. Remove the duplicate from row $rowNumber.';
        }
        huidRows[huid] = rowNumber;
      }
    }

    return null;
  }
}
